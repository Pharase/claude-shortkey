"""
TemplateIndex: in-memory search for shortkey templates (Python 3.9+ stdlib only).

Score = field-weighted BM25 (id 3.0, tags 2.5, desc 1.5, var names 1.0)
      + character-trigram Jaccard similarity (partial words and typos)
      + 0.15 * log1p(runs) usage boost
      (+ optional cosine similarity from a local embedding model)

Results below `min_score` are dropped, so a poor match returns [] instead of a
false positive.
"""
import hashlib
import json
import math
import os
import re
import sys
import urllib.request
from collections import Counter, defaultdict
from pathlib import Path

FIELD_WEIGHTS = {"id": 3.0, "tags": 2.5, "desc": 1.5, "vars": 1.0}
K1, B = 1.2, 0.75
MIN_COVERAGE = 0.34   # a result must match at least a third of the query's words

LANG_ALIASES = {
    "py": "python", "python3": "python", "python": "python",
    "js": "javascript", "node": "javascript", "nodejs": "javascript", "javascript": "javascript", "mjs": "javascript",
    "ts": "typescript", "typescript": "typescript", "tsx": "typescript",
    "sh": "bash", "shell": "bash", "zsh": "bash", "bash": "bash",
    "go": "go", "golang": "go",
    "rs": "rust", "rust": "rust",
    "rb": "ruby", "ruby": "ruby",
    "php": "php",
    "java": "java",
    "cs": "csharp", "c#": "csharp", "csharp": "csharp", "dotnet": "csharp",
    "c": "c",
    "cpp": "cpp", "c++": "cpp", "cxx": "cpp",
    "ps": "powershell", "ps1": "powershell", "pwsh": "powershell", "powershell": "powershell",
    "r": "r", "rlang": "r",
    "lua": "lua",
    "kt": "kotlin", "kts": "kotlin", "kotlin": "kotlin",
    "abl": "abl", "progress": "abl", "openedge": "abl", "4gl": "abl",
    "dart": "dart",
    "flutter": "flutter",
    "appsscript": "appsscript", "apps-script": "appsscript", "apps_script": "appsscript", "gas": "appsscript",
    "gs": "appsscript", "googlescript": "appsscript", "google-script": "appsscript",
    "google-apps-script": "appsscript", "googleappsscript": "appsscript", "clasp": "appsscript",
    "apps script": "appsscript", "google apps script": "appsscript", "google script": "appsscript",
}
# Languages close enough to offer as a fallback (scored lower).
RELATED = {
    "javascript": {"typescript"}, "typescript": {"javascript"},
    "c": {"cpp"}, "cpp": {"c"},
    "java": {"kotlin"}, "kotlin": {"java"},
    "dart": {"flutter"}, "flutter": {"dart"},
    "appsscript": {"javascript"},
}

SYNONYM_GROUPS = [
    {"fetch", "http", "request", "curl", "download", "get", "url"},
    {"parse", "extract", "query", "read"},
    {"search", "find", "grep", "filter", "regex", "match"},
    {"db", "sqlite", "sql", "database"},
    {"archive", "backup", "tar", "zip", "compress"},
    {"summary", "summarize", "describe", "stat", "statistic"},
    {"server", "serve", "listen", "backend"},
    {"cli", "command", "argument", "arg", "option"},
    {"rename", "move", "bulk", "batch"},
    {"count", "frequency", "freq", "tally"},
    {"folder", "directory", "dir"},
    {"large", "big", "biggest", "largest", "size"},
    {"chart", "plot", "graph", "visualize"},
]
STOP = set("a an the to of in on for and or with from into by using use make create write "
           "script code program me my it that this some all please need want can how do i".split())
SUFFIXES = ("ation", "izer", "ing", "ed", "es", "s")


def norm_lang(lang):
    if not lang:
        return ""
    k = str(lang).strip().lower()
    return LANG_ALIASES.get(k, k)


def stem(w):
    for suf in SUFFIXES:
        if w.endswith(suf) and len(w) - len(suf) >= 3:
            w = w[: -len(suf)]
            break
    return w


def tokenize(text):
    return [stem(w) for w in re.findall(r"[a-z0-9]+", str(text).lower()) if w not in STOP]


def trigrams(text):
    s = " " + re.sub(r"[^a-z0-9]+", " ", str(text).lower()).strip() + " "
    return {s[i:i + 3] for i in range(len(s) - 2)} if len(s) >= 3 else set()


def jaccard(a, b):
    return len(a & b) / len(a | b) if a and b else 0.0


SYN = {}
for g in SYNONYM_GROUPS:
    stems = {stem(w) for w in g}
    for w in stems:
        SYN[w] = stems - {w}


def _doc_fields(tpl):
    return {
        "id": tokenize(tpl["id"].replace("-", " ").replace("_", " ")),
        "tags": [t for tag in tpl.get("tags", []) for t in tokenize(tag)],
        "desc": tokenize(tpl.get("desc", "")),
        "vars": [t for v in tpl.get("vars", {}) for t in tokenize(v.replace("_", " "))],
    }


class TemplateIndex:
    def __init__(self, templates, usage=None, min_score=2.5):
        self.min_score = min_score
        self.usage = usage or {}
        self.docs = {}
        self.tf = {}                 # id -> field -> Counter
        self.lens = {}               # id -> field -> length
        self.df = Counter()          # term -> number of docs containing it
        self.vocab = set()
        self.tri = {}                # id -> trigram set of id + tags
        avg = defaultdict(float)
        for tid, tpl in templates.items():
            fields = _doc_fields(tpl)
            self.docs[tid] = tpl
            self.tf[tid] = {f: Counter(toks) for f, toks in fields.items()}
            self.lens[tid] = {f: len(toks) for f, toks in fields.items()}
            for t in {t for toks in fields.values() for t in toks}:
                self.df[t] += 1
            self.vocab.update(t for toks in fields.values() for t in toks)
            self.tri[tid] = trigrams(tpl["id"].replace("-", " ") + " " + " ".join(tpl.get("tags", [])))
            for f in FIELD_WEIGHTS:
                avg[f] += len(fields[f])
        n = max(1, len(self.docs))
        self.n = n
        self.avg = {f: (avg[f] / n) or 1.0 for f in FIELD_WEIGHTS}
        self.vocab_tri = {t: trigrams(t) for t in self.vocab if len(t) >= 4}

    # ---------------------------------------------------------------- query
    def _expand(self, query):
        """Query terms with weights: originals 1.0, synonyms 0.5, typo fixes up to 0.8.
        Also records, per original word, the set of terms that can stand for it."""
        terms = {}
        self._groups = []
        for t in tokenize(query):
            before = set(terms)
            terms[t] = max(terms.get(t, 0), 1.0)
            for s in SYN.get(t, ()):
                terms[s] = max(terms.get(s, 0), 0.5)
            if t not in self.vocab and len(t) >= 4:
                qt = trigrams(t)
                best = sorted(((jaccard(qt, vt), v) for v, vt in self.vocab_tri.items()), reverse=True)[:2]
                for sim, v in best:
                    if sim >= 0.5:
                        terms[v] = max(terms.get(v, 0), round(0.8 * sim / 0.6, 3) if sim < 0.6 else 0.8)
                        for s in SYN.get(v, ()):
                            terms[s] = max(terms.get(s, 0), 0.4)
            self._groups.append((set(terms) - before) | {t})
        return terms

    def coverage(self, tid):
        """Share of the query's words that this template matches (directly or via synonym/typo)."""
        if not self._groups:
            return 0.0
        present = {t for f in self.tf[tid].values() for t in f}
        return sum(1 for g in self._groups if g & present) / len(self._groups)

    def _bm25(self, tid, terms):
        score = 0.0
        for t, qw in terms.items():
            df = self.df.get(t)
            if not df:
                continue
            idf = math.log(1 + (self.n - df + 0.5) / (df + 0.5))
            wtf = 0.0
            for f, fw in FIELD_WEIGHTS.items():
                tf = self.tf[tid][f].get(t, 0)
                if tf:
                    norm = 1 - B + B * self.lens[tid][f] / self.avg[f]
                    wtf += fw * tf / norm
            if wtf:
                score += qw * idf * wtf * (K1 + 1) / (wtf + K1)
        return score

    def score(self, tid, terms, qtri):
        lex = self._bm25(tid, terms)
        if lex <= 0:
            return 0.0
        return lex + 2.0 * jaccard(qtri, self.tri[tid]) + 0.15 * math.log1p(self.usage.get(tid, 0))

    def search(self, task, lang="", top_k=3, min_score=None):
        """Return [(score, template, note)] best first. note is '' or 'other language'."""
        cut = self.min_score if min_score is None else min_score
        terms = self._expand(task)
        if not terms:
            return []
        qtri = trigrams(task)
        lang = norm_lang(lang)

        def run(ids, factor=1.0):
            out = []
            for tid in ids:
                s = self.score(tid, terms, qtri) * factor
                if s >= cut and self.coverage(tid) >= MIN_COVERAGE:
                    out.append((s, self.docs[tid]))
            return out

        exact = [t for t, d in self.docs.items() if not lang or d["lang"] == lang]
        hits = [(s, t, "") for s, t in run(exact)]
        if lang and not hits:   # fallback: related languages first, then any other, scored lower
            related = [t for t, d in self.docs.items() if d["lang"] in RELATED.get(lang, ())]
            others = [t for t, d in self.docs.items() if d["lang"] != lang and t not in related]
            hits = [(s, t, "other language") for s, t in run(related, 0.8) + run(others, 0.6)]
        hits = _embed_rerank(task, hits)
        hits.sort(key=lambda x: (-x[0], x[1]["id"]))
        return hits[:top_k]


# -------------------------------------------------------- optional embeddings

EMBED_MODEL = os.environ.get("SHORTKEY_EMBED_MODEL", "")
EMBED_URL = os.environ.get("SHORTKEY_EMBED_URL", "http://localhost:11434/api/embeddings")
EMBED_WEIGHT = float(os.environ.get("SHORTKEY_EMBED_WEIGHT", "3.0"))
EMBED_CACHE = Path(os.environ.get("SHORTKEY_HOME", str(Path.home() / ".claude-shortkey"))) / "embed_cache.json"
_cache = None


def _embed(text):
    req = urllib.request.Request(EMBED_URL, data=json.dumps({"model": EMBED_MODEL, "prompt": text}).encode(),
                                 headers={"content-type": "application/json"}, method="POST")
    with urllib.request.urlopen(req, timeout=20) as r:
        data = json.load(r)
    return data.get("embedding") or (data.get("embeddings") or [[]])[0]


def _cos(a, b):
    num = sum(x * y for x, y in zip(a, b))
    den = math.sqrt(sum(x * x for x in a)) * math.sqrt(sum(y * y for y in b))
    return num / den if den else 0.0


def _doc_text(tpl):
    return f"{tpl['id']} {tpl.get('desc', '')} {' '.join(tpl.get('tags', []))} {' '.join(tpl.get('vars', {}))}"


def _embed_rerank(task, hits, pool=20):
    """Blend cosine similarity into lexical scores when SHORTKEY_EMBED_MODEL is set."""
    global _cache
    if not EMBED_MODEL or not hits:
        return hits
    try:
        if _cache is None:
            _cache = json.loads(EMBED_CACHE.read_text()) if EMBED_CACHE.exists() else {}
        q = _embed(task)
        changed = False
        out = []
        for i, (s, tpl, note) in enumerate(sorted(hits, key=lambda h: -h[0])):
            if i >= pool:
                out.append((s, tpl, note))
                continue
            text = _doc_text(tpl)
            key = hashlib.sha256((EMBED_MODEL + "\0" + text).encode()).hexdigest()
            if key not in _cache:
                _cache[key] = _embed(text)
                changed = True
            out.append((s + EMBED_WEIGHT * _cos(q, _cache[key]), tpl, note))
        if changed:
            EMBED_CACHE.parent.mkdir(parents=True, exist_ok=True)
            EMBED_CACHE.write_text(json.dumps(_cache))
        return out
    except Exception as e:  # embedding server down: keep lexical ranking
        print(f"[shortkey] embedding rerank skipped: {e}", file=sys.stderr)
        return hits
