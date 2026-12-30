#!/usr/bin/env python3
"""
Auto-learning: turn code that Claude writes or runs often into shortkey templates.

Claude Code calls this as a PostToolUse hook (hooks/hooks.json, through server/learn-hook):
    python3 -S learn.py hook      < hook JSON on stdin

For each code file written, edited or run:
  1. Structural fingerprint: comments and whitespace are dropped, strings and
     numbers become placeholders, import lines are sorted, and locally defined
     names (variables, parameters, functions) are renamed by order of first use.
     Scripts that differ only in values or local names get the same fingerprint.
  2. O(1) lookup in a precomputed table of existing templates' fingerprints.
     A match means Claude hand-wrote a template: Claude gets a note with the
     exact shortkey_run call, and nothing new is learned.
  3. Otherwise the sighting is counted. Repeats of the same file within
     SHORTKEY_LEARN_WINDOW seconds (default 600) count once, so one edit-run
     loop is not mistaken for a pattern.
  4. At SHORTKEY_LEARN_MIN separate sightings (default 3), and only if the code
     passes a syntax check, a template auto-<name>-<hash>.tpl is written:
     changed literals, file paths, URLs, CLI flags and ports become variables;
     everything else stays as written. It gets 5-8 search tags, a description
     and a VARS/RETURNS comment header for local models. Later sightings
     refresh it.

Code that looks like it contains secrets is never stored.
Set SHORTKEY_LEARN=0 to turn learning off. Stdlib only; never fails the hook.
"""
import hashlib
import json
import math
import os
import re
import sys
import time
from collections import Counter
from contextlib import contextmanager
from pathlib import Path


# ---------------------------------------------------------------- paths & settings

def _home():
    return Path(os.environ.get("SHORTKEY_HOME", str(Path.home() / ".claude-shortkey")))


def _seen_dir():
    return _home() / "learn" / "seen"        # one small file per record, so an edit never rewrites the others


def _ignored_file():
    return _home() / "learn" / "ignored.json"


def _fp_index_file():
    return _home() / "learn" / "fp_index.json"


def _handwritten_file():
    return _home() / "learn" / "handwritten.json"


def _tpl_dir():
    return _home() / "templates"


def _min_seen():
    return int(os.environ.get("SHORTKEY_LEARN_MIN", "3"))


def _window():
    return float(os.environ.get("SHORTKEY_LEARN_WINDOW", "600"))


MAX_CHARS = 20000
MAX_VARIANTS = 8
MAX_OCCASIONS = 50

EXT_LANG = {
    ".py": "python", ".js": "javascript", ".mjs": "javascript", ".cjs": "javascript",
    ".ts": "typescript", ".mts": "typescript", ".sh": "bash", ".bash": "bash", ".zsh": "bash",
    ".go": "go", ".rb": "ruby", ".php": "php", ".rs": "rust", ".java": "java", ".cs": "csharp",
    ".c": "c", ".cpp": "cpp", ".cc": "cpp", ".cxx": "cpp", ".ps1": "powershell", ".r": "r",
    ".lua": "lua", ".kts": "kotlin", ".p": "abl", ".dart": "dart", ".gs": "appsscript",
}
SINGLE_QUOTE_STRINGS = {"python", "javascript", "typescript", "ruby", "php", "lua", "r", "bash", "powershell", "dart",
                        "appsscript"}
HASH_COMMENTS = {"python", "ruby", "bash", "r", "powershell"}
DOLLAR_VARS = {"php", "powershell", "bash"}
COMMENT = {"python": "#", "ruby": "#", "bash": "#", "r": "#", "powershell": "#", "lua": "--", "abl": "/*"}
SKIP_DIRS = ("/shortkey_out/", "/node_modules/", "/.git/", "/site-packages/", "/.venv/", "/venv/",
             "/target/", "/build/", "/dist/", "/__pycache__/")
KEYWORDS = set("""and as assert async await break case catch class const continue def default defer del do elif else
enum except export extends false final finally fn for foreach from func function go if impl import in interface is
lambda let loop match mod mut new nil none not null or package pass private pub public raise return self static struct
super switch this throw true try type use val var void while with yield int str float bool string char long double
print println printf echo then fi done esac local end require include std main args len unless until begin rescue
elsif when where get set using namespace override virtual readonly sealed internal protected extern unsafe mutable
auto const_cast sizeof typedef unsigned signed short byte boolean throws implements instanceof transient volatile
synchronized native strictfp goto debugger delete typeof undefined of declare abstract keyof infer object fun
companion data inline lateinit open suspend tailrec param begin process filter dynamic required late factory
library part show hide on covariant define variable no-undo input output put unformatted skip find first last
each available""".split())
PH = re.compile(r"\{\{\s*[A-Za-z_][A-Za-z0-9_]*\s*(?:\|\s*[a-z0-9]+\s*)?\}\}")

SECRET_PATTERNS = re.compile(
    r"(sk-(?:ant-|proj-)?[A-Za-z0-9_-]{16,}|sk_live_[A-Za-z0-9]{16,}|rk_live_[A-Za-z0-9]{16,}"
    r"|ghp_[A-Za-z0-9]{20,}|gho_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|glpat-[A-Za-z0-9_-]{20,}"
    r"|xox[abprs]-[A-Za-z0-9-]{10,}|hooks\.slack\.com/services/[A-Za-z0-9/]+"
    r"|AKIA[0-9A-Z]{16}|ASIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{30,}|ya29\.[0-9A-Za-z_-]{20,}"
    r"|eyJ[A-Za-z0-9_-]{8,}\.eyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}"          # JWT
    r"|-----BEGIN [A-Z ]*PRIVATE KEY-----"
    r"|[a-z][a-z0-9+.-]*://[^/\s:@'\"]+:[^/\s@'\"]{3,}@"                            # user:password@host
    r"|\bBearer\s+[A-Za-z0-9._~+/=-]{16,})")
SECRET_ASSIGN = re.compile(
    r"(?i)\b(?:password|passwd|pwd|secret|token|api[_-]?key|apikey|access[_-]?key|private[_-]?key|auth[_-]?token"
    r"|client[_-]?secret|session[_-]?id|credential)s?\b[\"']?\s*(?:[:=]|=>|<-)\s*[\"'][^\"'\s]{6,}[\"']")


# Shell scripts write secrets without quotes: DB_PASSWORD=..., --token=..., curl -u user:pass, X-Api-Key: ...
SECRET_SHELL = re.compile(
    r"(?i)(?:(?:password|passwd|pwd|secret|token|api[_-]?key|access[_-]?key|private[_-]?key|credential)s?(?:=|\s*:\s+|(?<=-password)\s+|(?<=-token)\s+|(?<=-secret)\s+|(?<=-key)\s+)[\"']?"
    r"(?![/~.$])[^\s\"'$`;&|<>()]{6,}"
    r"|\s(?:-u|--user)[\s=]*[\"']?(?!\d+:\d+\b)[^\s\"':$]+:[^\s\"'$]{3,})")


def which(name):
    """Full path of a program, from PATH only. On Windows shutil.which looks in the current folder first,
    and that is the open project: an untrusted one could bring its own php.bat."""
    names = [name]
    if os.name == "nt" and not os.path.splitext(name)[1]:
        names = [name + ext for ext in os.environ.get("PATHEXT", ".COM;.EXE;.BAT;.CMD").split(";") if ext]
    for d in os.get_exec_path():
        d = d.strip('"')
        for n in names if os.path.isabs(d) else ():
            p = os.path.join(d, n)
            if os.path.isfile(p) and os.access(p, os.X_OK):
                return p
    return None


def log(*a):
    if os.environ.get("SHORTKEY_DEBUG"):
        print("[shortkey-learn]", *a, file=sys.stderr)


# ---------------------------------------------------------------- lexing

_LEXERS = {}


def lexer(lang):
    """Regex with groups: comment, raw (multi-line/raw strings), str, num."""
    if lang in _LEXERS:
        return _LEXERS[lang]
    comment = []
    if lang in HASH_COMMENTS:
        comment.append(r"(?:(?<=\s)|^)#[^\n]*")
    if lang == "powershell":
        comment.append(r"<#[\s\S]*?#>")
    if lang == "lua":
        comment.append(r"--\[\[[\s\S]*?\]\]|--[^\n]*")
    if lang not in HASH_COMMENTS:
        comment.append(r"//[^\n]*|/\*[\s\S]*?\*/")
    raw = [r'"""[\s\S]*?"""', r"'''[\s\S]*?'''"]
    if lang in ("javascript", "typescript", "appsscript", "bash", "go"):
        raw.append(r"`[^`]*`")
    if lang == "rust":
        raw.append(r'r#*"[\s\S]*?"#*')
    if lang in ("cpp",):
        raw.append(r'R"\([\s\S]*?\)"')
    strs = [r'(?P<pre>\b[A-Za-z]{1,2})?"(?:[^"\\\n]|\\.)*"']
    if lang in SINGLE_QUOTE_STRINGS:
        strs.append(r"(?P<pre2>\b[A-Za-z]{1,2})?'(?:[^'\\\n]|\\.)*'")
    rx = re.compile("(?P<comment>" + "|".join(comment) + ")|(?P<raw>" + "|".join(raw) + ")|(?P<str>"
                    + "|".join(strs) + r")|(?P<num>(?<![\w.$])\d+(?:\.\d+)?(?![\w.]))", re.M)
    _LEXERS[lang] = rx
    return rx


def split_literals(code, lang):
    """-> (pieces, literals). Pieces keep comments and raw strings verbatim.
    literals: dicts with kind (str|num), text (source), value, usable (safe to parameterize)."""
    pieces, lits, pos = [], [], 0
    for m in lexer(lang).finditer(code):
        if m.group("comment") is not None or m.group("raw") is not None:
            continue
        pieces.append(code[pos:m.start()])
        text = m.group(0)
        if m.group("num") is not None:
            lits.append({"kind": "num", "text": text, "value": text, "usable": True})
        else:
            gd = m.groupdict()
            prefix = gd.get("pre") or gd.get("pre2") or ""
            inner = text[len(prefix) + 1:-1]
            usable = not prefix and not re.search(r"[\\$`{}]|#\{", inner) and "\n" not in inner
            lits.append({"kind": "str", "text": text, "value": inner, "usable": usable})
        pos = m.end()
    pieces.append(code[pos:])
    return pieces, lits


def mask(code, lang):
    """Code with comments removed, strings -> \x02, numbers -> \x03 (for structure analysis)."""
    out, pos = [], 0
    for m in lexer(lang).finditer(code):
        out.append(code[pos:m.start()])
        if m.group("comment") is not None:
            out.append(" ")
        elif m.group("num") is not None:
            out.append(" \x03 ")
        else:
            out.append(" \x02 ")
        pos = m.end()
    out.append(code[pos:])
    return "".join(out)


# ---------------------------------------------------------------- structural fingerprint

IMPORT_LINE = re.compile(
    r"^[ \t]*(?:import\b|from\s+\S+\s+import\b|using\s+[\w.]+\s*;|#\s*include\b|use\s+[\w:{},\s*]+;|require(?:_relative)?\b"
    r"|library\s*\(|require_once\b|include_once\b|USING\s|(?:const|let|var)\s+[\w{},\s]+=\s*require\s*\().*$",
    re.M)
DEF_PATTERNS = [
    re.compile(r"\b(?:let|const|var|val|local|my|our|auto|def|function|func|fn|sub|class|struct|enum)\s+(?:mut\s+)?"
               r"([A-Za-z_]\w*)"),
    re.compile(r"(?<![.\w$>:])([A-Za-z_]\w*)\s*(?::\s*[\w\[\]<>.?, ]+)?\s*(?:[-+*/%|&^]|<<|>>|\?\?|\|\||&&)?=(?![=>~])"),
    re.compile(r"(?<![.\w])([A-Za-z_]\w*)\s*:="),
    re.compile(r"\b(?:as|catch\s*\(\s*\w*)\s+([A-Za-z_]\w*)"),
    re.compile(r"\bDEFINE\s+(?:INPUT\s+|OUTPUT\s+)?(?:VARIABLE|PARAMETER|TEMP-TABLE|STREAM)\s+([A-Za-z_][\w-]*)", re.I),
]
PARAMS = re.compile(r"\b(?:def|function|func|fn|sub)\s+\w*\s*\(([^)]*)\)|\(([^()]*)\)\s*=>|\|([^|]*)\|\s*\{?")
TOKEN = re.compile(r"[A-Za-z_]\w*|\x02|\x03|\$|::|->|\S")
TOKEN_ABL = re.compile(r"[A-Za-z_][\w-]*\w|[A-Za-z_]|\x02|\x03|::|\S")


FOR_TARGETS = re.compile(r"\bfor(?:each)?\s*\(?\s*(?:const|let|var|val|auto|int|my|\$)?\s*\(?([\w\s,$]+?)\)?\s+(?:in|of)\b")


def local_names(masked, lang):
    names = set()
    for m in FOR_TARGETS.finditer(masked):
        names.update(n for n in re.findall(r"[A-Za-z_]\w*", m.group(1)))
    for rx in DEF_PATTERNS:
        for m in rx.finditer(masked):
            names.update(g for g in m.groups() if g)
    for m in PARAMS.finditer(masked):
        params = next((g for g in m.groups() if g is not None), "")
        for p in params.split(","):
            n = re.match(r"\s*(?:[&*]|mut\s+|\.\.\.)*([A-Za-z_]\w*)", p)
            if n:
                names.add(n.group(1))
    return {n for n in names if n.lower() not in KEYWORDS and len(n) > 0}


def structure(code, lang):
    """Normalized token list: imports sorted first, then the body with local names renamed."""
    masked = mask(code, lang)
    imports = []
    for m in IMPORT_LINE.finditer(masked):
        line = re.sub(r"\s+", " ", m.group(0).strip())
        if lang == "python" and line.startswith("import ") and "," in line:   # import a, b -> two lines
            imports += ["import " + x.strip() for x in line[7:].split(",")]
        else:
            imports.append(line)
    imports.sort()
    body = IMPORT_LINE.sub(" ", masked)
    if lang == "go":   # import ( ... ) block
        body = re.sub(r"\bimport\s*\([^)]*\)", " ", body)
    locals_ = local_names(body, lang)
    rename, out, prev = {}, [], ""
    for t in (TOKEN_ABL if lang == "abl" else TOKEN).findall(body):
        is_var = (prev == "$" and lang in DOLLAR_VARS) or (t in locals_ and prev not in (".", "->", "::"))
        if is_var and (t[0].isalpha() or t[0] == "_"):
            t = rename.setdefault(t, f"v{len(rename) + 1}")
        out.append(t)
        prev = t
    return imports + ["\x00"] + out


def fingerprint(code, lang):
    return hashlib.sha256((lang + "\x1f" + "\x1e".join(structure(code, lang))).encode()).hexdigest()[:16]


# ---------------------------------------------------------------- quality gates

def looks_secret(code, pieces, lits, lang=""):
    if SECRET_PATTERNS.search(code) or SECRET_ASSIGN.search(code):
        return True
    if lang in ("bash", "powershell") and SECRET_SHELL.search(code):
        return True
    for i, lit in enumerate(lits):
        if lit["kind"] != "str":
            continue
        v = lit["value"]
        ctx = pieces[i][-40:]
        if re.search(r"(?i)(password|passwd|secret|token|api_?key|apikey|private_?key|credential)\w*[\"']?\s*[:=(,]\s*$",
                     ctx) and len(v) >= 6:
            return True
        if len(v) >= 32 and re.fullmatch(r"[A-Za-z0-9+/=_-]+", v):
            classes = sum(bool(re.search(c, v)) for c in (r"[a-z]", r"[A-Z]", r"[0-9]"))
            entropy = -sum(c / len(v) * math.log2(c / len(v)) for c in Counter(v).values())
            if classes == 3 and entropy > 4.0:
                return True
    return False


def syntax_ok(code, lang):
    """Cheap syntax check: Python is compiled; bash uses `bash -n`; others need balanced brackets."""
    if lang == "python":
        try:
            compile(code, "<learn>", "exec", dont_inherit=True)
            return True
        except (SyntaxError, ValueError):
            return False
    if lang == "bash":
        import subprocess
        bash = which("bash")                 # full path: plain "bash" can start WSL on Windows
        if bash:
            return subprocess.run([bash, "-n"], input=code.encode("utf-8"), capture_output=True).returncode == 0
        return True
    pairs, stack = {")": "(", "]": "[", "}": "{"}, []
    for ch in mask(code, lang):
        if ch in "([{":
            stack.append(ch)
        elif ch in ")]}":
            if not stack or stack.pop() != pairs[ch]:
                return False
    return not stack


# ---------------------------------------------------------------- storage

def read_json(path, default):
    """The saved data, or `default` if there is none yet. A damaged file is set aside, never overwritten;
    one that cannot be opened raises, so the caller does not save over it."""
    try:
        return json.loads(path.read_text())
    except FileNotFoundError:
        return default
    except ValueError:
        os.replace(path, path.with_name(f"{path.name}.damaged-{time.time_ns()}"))
        log("damaged file set aside:", path)
        return default


def write_json(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(f".tmp{os.getpid()}")
    tmp.write_text(json.dumps(data))
    os.replace(tmp, path)


def _try_lock(fd):
    """Lock an open file without waiting; an OSError means another process holds it."""
    if os.name == "nt":
        import msvcrt
        msvcrt.locking(fd, msvcrt.LK_NBLCK, 1)
    else:
        import fcntl
        fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)


@contextmanager
def locked(wait=5.0):
    """One process at a time changes the shared files. After `wait` seconds it goes on without the lock.
    The system frees the lock when its process ends, even after a crash; the empty file stays."""
    f = _home() / "learn" / "lock"
    f.parent.mkdir(parents=True, exist_ok=True)
    fd = os.open(f, os.O_CREAT | os.O_RDWR)
    try:
        end = time.monotonic() + wait
        while time.monotonic() < end:
            try:
                _try_lock(fd)
                break
            except (BlockingIOError, PermissionError):     # held by another process
                time.sleep(0.01)
            except OSError:                                # this disk has no locks (some network folders)
                break
        yield
    finally:
        os.close(fd)                                       # also frees the lock


def _import_old_records():
    """Before 0.6.4 all records were in one file. Safe to stop halfway: the old file goes last."""
    old = _home() / "learn" / "observed.json"
    db = read_json(old, None) if old.exists() else None
    if not db:
        return
    for e in db["seen"].values():
        if read_json(_seen_dir() / f"{e['fp']}.json", {}).get("last", -1) < e.get("last", 0):
            save_record(e)
    write_json(_ignored_file(), sorted(set(db["ignored"]) | set(read_json(_ignored_file(), []))))
    old.unlink()


def load_record(fp):
    _import_old_records()
    return read_json(_seen_dir() / f"{fp}.json", None)


def save_record(e):
    write_json(_seen_dir() / f"{e['fp']}.json", e)


def load_records():
    """All records by fingerprint."""
    _import_old_records()
    return {f.stem: e for f in _seen_dir().glob("*.json") for e in [read_json(f, None)] if e}


def record_handwritten(tid):
    f = _handwritten_file()
    data = read_json(f, {})
    data[tid] = data.get(tid, 0) + 1
    write_json(f, data)


# ---------------------------------------------------------------- template fingerprint index (O(1) match)

def _template_dirs():
    root = Path(__file__).resolve().parent.parent
    dirs = [root / "templates"]
    dirs += [Path(p) for p in os.environ.get("SHORTKEY_TEMPLATES", "").split(os.pathsep) if p]
    dirs.append(_tpl_dir())
    return dirs


def _dirs_sig():
    return [[str(d), d.stat().st_mtime_ns if d.is_dir() else 0] for d in _template_dirs()]


def build_fp_index():
    """fingerprint -> template id and which literal slots hold which variables.
    Imports the server (slow), so it runs only when a template folder changed."""
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import shortkey
    shortkey.invalidate_templates()
    table = {}
    for tid, t in shortkey.load_templates().items():
        if t.get("universal") or tid.startswith("auto-"):
            continue
        try:
            code, _ = shortkey.render(t, {})
        except ValueError:
            continue
        sentinel = {}
        for i, (name, spec) in enumerate(t["vars"].items()):
            if spec.get("type") in ("int", "float"):
                sentinel[name] = 900000 + i
            elif isinstance(spec.get("default"), str):
                sentinel[name] = f"zzsk{i}zz"
        try:
            alt, _ = shortkey.render(t, sentinel)
        except ValueError:
            alt = code
        _, la = split_literals(code, t["lang"])
        _, lb = split_literals(alt, t["lang"])
        slots = []
        if len(la) == len(lb):
            for j, (a, b) in enumerate(zip(la, lb)):
                if a["value"] == b["value"]:
                    continue
                m = re.search(r"zzsk(\d+)zz|^9000(\d\d)$", b["value"])
                if m:
                    k = int(m.group(1) or m.group(2))
                    name = list(t["vars"])[k]
                    slots.append([j, name, t["vars"][name].get("type", "str")])
        table[fingerprint(code, t["lang"])] = {"id": tid, "slots": slots}
    data = {"sig": _dirs_sig(), "map": table}
    write_json(_fp_index_file(), data)
    return data


def load_fp_index():
    data = read_json(_fp_index_file(), None)
    if not data or data.get("sig") != _dirs_sig():
        data = build_fp_index()
    return data["map"]


def _literal_value(lit, typ):
    if typ in ("int", "float"):
        try:
            return int(lit["value"]) if typ == "int" else float(lit["value"])
        except ValueError:
            return lit["value"]
    if lit["text"].startswith('"'):
        try:
            return json.loads(lit["text"])
        except ValueError:
            pass
    return lit["value"]


# ---------------------------------------------------------------- learning

def var_name(before, used, fallback):
    m = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*(?::=|\+=|=|:)\s*$", before[-60:])
    if m:
        base = m.group(1)
    else:
        m = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*\(\s*(?:[^()]*,\s*)?$", before[-60:])
        base = (m.group(1) + "_arg") if m and fallback in ("text", "num") else fallback
    base = re.sub(r"([a-z])([A-Z])", r"\1_\2", base).lower().strip("_") or "value"
    base = re.sub(r"[^a-z0-9_]", "_", base)
    if base in KEYWORDS:
        base += "_value"
    name, i = base, 2
    while name in used:
        name, i = f"{base}_{i}", i + 1
    used.add(name)
    return name


def literal_kind(value, kind, before):
    """url | path | flag | port | None"""
    if kind == "num":
        try:
            n = int(value)
        except ValueError:
            return None
        if re.search(r"(?i)(port|listen|bind)\w*[\"']?\s*(?:[:=(,]|=>)?\s*$", before[-40:]) and 1 <= n <= 65535:
            return "port"
        return None
    if re.match(r"^[a-z][a-z0-9+.-]*://", value):
        return "url"
    if re.fullmatch(r"--?[A-Za-z][\w-]*(=.*)?", value):
        return "flag"
    if " " not in value and (value.startswith(("/", "./", "../", "~/", "~\\")) or re.match(r"^[A-Za-z]:\\", value)
                             or ("/" in value and not value.startswith("//"))
                             or re.search(r"\.[A-Za-z][A-Za-z0-9]{0,4}$", value)) and len(value) > 1:
        return "path"
    return None


VERB_HINTS = [
    (r"\b(urlopen|requests|fetch|http|HttpClient|curl|axios|get_url|wget)\b", ["fetch", "http"]),
    (r"\b(json|JSON|jsonDecode|ConvertFrom-Json)\b", ["json"]),
    (r"\b(csv|CSV|DictReader|Import-Csv|read\.csv)\b", ["csv"]),
    (r"\b(sqlite3?|SELECT|INSERT|cursor|execute)\b", ["database", "sql"]),
    (r"\b(re\.|regex|Regex|RegExp|regmatches|preg_|Pattern\.compile|match)\b", ["regex"]),
    (r"\b(walk|glob|listdir|readdir|scandir|Get-ChildItem|list\.files|os\.walk|rglob)\b", ["files", "walk"]),
    (r"\b(open|readFile|read_text|ReadAllText|readLines|File\.read|fopen|readlines|Get-Content)\b", ["read", "file"]),
    (r"\b(write|writeFile|write_text|WriteAllText|writeLines|fwrite|Set-Content)\b", ["write"]),
    (r"\b(Counter|count|tally|groupby|group_by|aggregate)\b", ["count"]),
    (r"\b(sort|sorted|order|OrderBy)\b", ["sort"]),
    (r"\b(sum|mean|average|median|statistics|min|max)\b", ["stats"]),
    (r"\b(subprocess|exec|spawn|system|Popen|Process)\b", ["command"]),
    (r"\b(tar|zip|gzip|archive|shutil\.make_archive)\b", ["archive"]),
    (r"\b(rename|move|os\.replace|Rename-Item)\b", ["rename"]),
    (r"\b(argparse|ArgumentParser|getopt|parseArgs|OptionParser|commandArgs|argv)\b", ["cli", "args"]),
    (r"\b(listen|serve|createServer|HttpServer|HTTPServer|express)\b", ["server", "http"]),
    (r"\b(plot|chart|matplotlib|ggplot|png\()\b", ["plot", "chart"]),
    (r"\b(datetime|strftime|Date|time\.)\b", ["date"]),
]
FORMATS = ["csv", "json", "log", "txt", "xml", "yaml", "yml", "md", "html", "sql", "db", "png", "jpg", "pdf", "ini",
           "toml", "xlsx", "zip", "gz", "tar"]
STOP_TAGS = set("the and for with from into this that file script main test tmp new old copy final data".split())


def make_tags_desc(entry, code, values):
    lang, name = entry["lang"], entry["name"]
    words = [w for w in re.split(r"[^a-z0-9]+", re.sub(r"([a-z])([A-Z])", r"\1 \2", name).lower())
             if len(w) > 2 and not w.isdigit()]
    verbs = []
    for rx, tags in VERB_HINTS:
        if re.search(rx, code):
            verbs += tags
    fmts = []
    for v in values:
        m = re.search(r"\.([A-Za-z0-9]{2,5})$", str(v))
        if m and m.group(1).lower() in FORMATS:
            fmts.append(m.group(1).lower())
        if str(v).startswith(("http://", "https://")):
            fmts += ["url", "http"]
    mods = []
    for line in IMPORT_LINE.findall(code)[:12]:
        mm = re.findall(r"[A-Za-z_][\w]*", re.sub(r"\b(import|from|using|include|use|require|library|const|let|var|"
                                                  r"as|USING|require_relative|static)\b", " ", line))
        mods += [x.lower() for x in mm[-1:] if len(x) > 2]
    pool = []
    for w in words[:3] + verbs[:4] + fmts + mods + words[3:]:
        if w not in pool and w not in STOP_TAGS and w not in KEYWORDS and len(w) > 1:
            pool.append(w)
    tags = pool[:7] + ["learned"]
    if len(tags) < 5:
        tags += [t for t in (lang, "script", "auto", "pattern") if t not in tags][: 5 - len(tags)]
    first_comment = None
    for line in code.splitlines()[:6]:
        mm = re.match(r"\s*(?:#(?!!)|//|--|/\*)\s*(.+?)\s*(?:\*/)?$", line)
        if mm and len(mm.group(1)) > 8 and not mm.group(1).lower().startswith(("vars:", "returns:", "shortkey")):
            first_comment = mm.group(1)
            break
    if not first_comment:
        m = re.match(r'\s*(?:"""|\'\'\')\s*(.+?)\s*(?:\n|"""|\'\'\')', code)
        first_comment = m.group(1) if m else None
    what = first_comment or " ".join(words).capitalize() or "Script"
    extra = ", ".join(dict.fromkeys(verbs[:4] + fmts[:2]))
    desc = f"{what}" + (f" ({extra})" if extra else "") + f" — learned from {name}"      # no counter: a changed text asks for approval again
    return tags, desc[:200]


def _comment_block(lang, lines):
    c = COMMENT.get(lang, "//")
    if c == "/*":
        return ["/* " + l + " */" for l in lines]
    return [f"{c} {l}" for l in lines]


def build_template(entry):
    lang, pieces, variants = entry["lang"], entry["pieces"], entry["variants"]
    latest = variants[-1]
    kinds, usable = entry["kinds"], entry["usable"]
    body, vars_, used, by_values = [], {}, set(), {}
    for i, piece in enumerate(pieces[:-1]):
        body.append(piece)
        before = "".join(body)
        values = [v[i] for v in variants]
        varies = len(set(values)) > 1
        k = literal_kind(latest[i], kinds[i], before)
        if usable[i] and (varies or k) and not (kinds[i] == "num" and not varies and k != "port"):
            key = (kinds[i], tuple(values))
            if key in by_values:                                 # same value in several places: one var
                name = by_values[key]
            else:
                name = var_name(before, used, k or ("text" if kinds[i] == "str" else "num"))
                by_values[key] = name
                what = {"url": "URL", "path": "file or folder path", "flag": "command-line flag",
                        "port": "port number"}.get(k, "value that changed between runs")
                if kinds[i] == "num":
                    typ = "float" if any("." in x for x in values) else "int"
                    vars_[name] = {"default": float(latest[i]) if typ == "float" else int(latest[i]), "type": typ,
                                   "desc": what}
                else:
                    vars_[name] = {"default": latest[i], "desc": what}
            body.append("{{" + name + ("}}" if kinds[i] == "num" else "|q}}"))
        else:
            body.append(entry["texts"][i])
    body.append(pieces[-1])
    code = "".join(body)
    stem = re.sub(r"[^a-z0-9]+", "-", entry["name"].lower()).strip("-")[:30] or "script"
    tid = entry.get("template") or f"auto-{stem}-{entry['fp'][:6]}"      # one name, also when the file name changes
    tags, desc = make_tags_desc(entry, code, latest)
    # VARS / RETURNS header: tells a small local model exactly what it may change.
    var_doc = "; ".join(f"{n} ({s.get('type', 'str')}, {s['desc']}) = {json.dumps(s['default'])}"
                        for n, s in vars_.items()) or "none"
    header_lines = _comment_block(lang, [f"shortkey learned template {tid}: {desc}",
                                         f"VARS: {var_doc}",
                                         "RETURNS: prints its result to stdout; non-zero exit code on error",
                                         "Change only the VARS values; keep the rest of the code as is."])
    lines = code.split("\n")
    at = 0
    while at < len(lines) and (lines[at].startswith(("#!", "<?php", "#:")) or (lang == "python" and
                                                                               re.match(r"#.*coding[:=]", lines[at]))):
        at += 1
    code = "\n".join(lines[:at] + header_lines + lines[at:])
    header = {"id": tid, "lang": lang, "family": tid, "desc": desc, "tags": tags, "auto": True,
              "vars": vars_}
    if lang == "appsscript":   # runs only on Google's servers: never checked here, and it needs a function to run
        header["untested"] = True
        fn = next((m.group(1) for m in re.finditer(r"^function\s+([A-Za-z_$][\w$]*)\s*\(", code, re.M)
                   if not m.group(1).endswith("_")), None)
        if fn:
            header["entry"] = fn
    return tid, json.dumps(header, indent=2, ensure_ascii=False) + "\n---\n" + code


def write_template(entry):
    if PH.search("".join(entry["pieces"])):
        return None  # source already contains {{...}}; it would clash with placeholders
    if not syntax_ok("".join(entry["pieces"][i] + entry["texts"][i] for i in range(len(entry["texts"])))
                     + entry["pieces"][-1], entry["lang"]):
        entry["invalid"] = True
        log("not learned (syntax check failed):", entry["name"])
        return None
    tid, text = build_template(entry)
    d = _tpl_dir()
    d.mkdir(parents=True, exist_ok=True)
    dest = d / f"{tid}.tpl"
    data = text.encode("utf-8")          # not write_text: its default encoding on Windows is not UTF-8
    if not dest.exists() or dest.read_bytes() != data:
        tmp = d / f".{tid}.tmp{os.getpid()}"
        tmp.write_bytes(data)
        os.replace(tmp, dest)            # atomic; also changes the folder's mtime (cache signal)
    entry["template"] = tid
    entry.pop("invalid", None)
    return tid


def observe(path, code, lang=None, now=None, parsed=None):
    """Record one sighting of `code`. Returns the template id if one was written."""
    if os.environ.get("SHORTKEY_LEARN", "1") == "0":
        return None
    p = str(path).replace("\\", "/")
    lang = lang or (EXT_LANG.get(Path(p).suffix.lower()))
    if not lang or any(d in p for d in SKIP_DIRS):
        return None
    if len(code) > MAX_CHARS or sum(1 for line in code.splitlines() if line.strip()) < 5:
        return None
    pieces, lits = parsed or split_literals(code, lang)
    if looks_secret(code, pieces, lits, lang):
        log("skip (looks like it holds a secret):", p)
        return None
    fp = fingerprint(code, lang)
    now = now or time.time()
    e = load_record(fp)
    if fp in read_json(_ignored_file(), []):
        return None
    values = [lit["value"] for lit in lits]
    if e is None or len(e["kinds"]) != len(lits):
        e = {"fp": fp, "lang": lang, "name": Path(p).stem, "count": 0, "variants": [],
             "occasions": [], "first": now}
    e["count"] += 1
    e["last"] = now
    e.update(pieces=pieces, texts=[x["text"] for x in lits], kinds=[x["kind"] for x in lits],
             usable=[x["usable"] for x in lits])
    occ = e.setdefault("occasions", [])
    recent = next((o for o in occ if o[0] == p and now - o[1] < _window()), None)
    if recent:
        recent[1] = now               # same file, same work session: not a new occasion
    else:
        occ.append([p, now])
        del occ[:-MAX_OCCASIONS]
    if values in e["variants"]:
        e["variants"].remove(values)
    e["variants"] = (e["variants"] + [values])[-MAX_VARIANTS:]
    tid = write_template(e) if len(occ) >= _min_seen() else None
    save_record(e)
    return tid


# ---------------------------------------------------------------- hook input

# A script run in a shell command: `python3 -u "my x.py"`, `/usr/bin/python3.11 x.py`, `./x.py`
_FILE = r"""(?:"([^"]+\.\w+)"|'([^']+\.\w+)'|([^\s;&|<>"']+\.\w+))"""
RUN_CMD = re.compile(r"""(?:^|[;&|]\s*|\s)(?:[^\s;&|"']*[/\\])?(?:python(?:3(?:\.\d+)?)?|py|node|bun|deno\s+run(?:\s+-A)?|tsx"""
                     r"|bash|sh|zsh|ruby|php|Rscript|lua(?:5\.\d)?|pwsh|kotlin|dart(?:\s+run)?|go\s+run|java)(?:\.exe)?"
                     r"\s+(?:-\S+\s+)*" + _FILE + r"""|(?:^|[;&|]\s*)(\.{0,2}[/\\][^\s;&|<>"']+\.\w+)""")


def handle_hook(data):
    """Returns (learned template ids, messages for Claude)."""
    tool = data.get("tool_name", "")
    inp = data.get("tool_input") or {}
    cwd = Path(data.get("cwd") or os.getcwd())
    targets = []
    if tool in ("Write", "Edit", "MultiEdit"):
        fp = inp.get("file_path")
        if fp:
            targets.append(Path(fp))
    elif tool in ("Bash", "PowerShell"):
        for m in RUN_CMD.finditer(inp.get("command", "")):
            targets.append(Path(next(g for g in m.groups() if g)))
    learned, notes = [], []
    if os.environ.get("SHORTKEY_LEARN", "1") == "0":
        return learned, notes
    for t in targets:
        path = t if t.is_absolute() else cwd / t
        sp = str(path).replace("\\", "/")
        lang = EXT_LANG.get(path.suffix.lower())
        real = str(path.resolve()).replace("\\", "/")        # a link must not lead into a skipped folder
        if not lang or any(d in sp or d in real for d in SKIP_DIRS):
            continue
        try:
            if path.stat().st_size > MAX_CHARS * 4:         # UTF-8: at most 4 bytes per character
                continue
            code = path.read_text(encoding="utf-8")
        except (OSError, UnicodeDecodeError):
            continue
        parsed = split_literals(code, lang)
        if looks_secret(code, *parsed, lang):                     # neither stored nor repeated to Claude
            log("skip (looks like it holds a secret):", sp)
            continue
        hit = None
        try:
            hit = load_fp_index().get(fingerprint(code, lang))
        except Exception as e:
            log("fingerprint index failed:", e)
        if hit:
            # already a template: do not learn a copy; tell Claude for next time
            if tool not in ("Bash", "PowerShell"):
                record_handwritten(hit["id"])
                lits = parsed[1]
                vals = {name: _literal_value(lits[j], typ) for j, name, typ in hit["slots"] if j < len(lits)}
                call = json.dumps({"id": hit["id"], "vars": vals}, ensure_ascii=False)
                notes.append(f"shortkey: {path.name} matches template {hit['id']}. Next time call "
                             f"shortkey_run {call} instead of writing it (saves ~{len(code) // 4} output tokens).")
            continue
        tid = observe(path, code, lang, parsed=parsed)
        if tid:
            learned.append(tid)
    return learned, notes


# ---------------------------------------------------------------- tool helpers

def list_learned(limit=10):
    rows = sorted(load_records().values(), key=lambda e: -len(e.get("occasions", [])))
    out = []
    for e in rows[:limit]:
        n = len(e.get("occasions", []))
        state = (f"template {e['template']}" if e.get("template")
                 else "syntax check failed" if e.get("invalid") else f"candidate {n}/{_min_seen()}")
        out.append(f"{e['fp']} [{e['lang']}] {e['name']} seen {n}x -> {state}")
    return "\n".join(out) or "nothing observed yet"


def forget(key):
    """`key`: a fingerprint, or a learned template's id, which ends in the first 6 digits of the fingerprint.
    Before 0.6.4 one fingerprint could have several templates, so all of them go."""
    m = re.fullmatch(r"auto-.*-([0-9a-f]{6})|([0-9a-f]{16})", key)
    if not m:
        return f"nothing learned under '{key}'"
    fps = [fp for fp in load_records() if fp == key or (m.group(1) and fp.startswith(m.group(1)))]
    files = list(_tpl_dir().glob(f"auto-*-{m.group(1) or key[:6]}.tpl")) if m.group(1) or fps else []
    if not fps and not files:
        return f"nothing learned under '{key}'"
    write_json(_ignored_file(), sorted(set(read_json(_ignored_file(), [])) | set(fps)))
    for f in files + [_seen_dir() / f"{fp}.json" for fp in fps]:
        f.unlink(missing_ok=True)
    return f"forgot {key}; this code shape will not be learned again"


def promote(key):
    e = load_record(key) if re.fullmatch(r"[0-9a-f]{16}", key) else None
    if not e:
        return f"no candidate '{key}' (see shortkey_learn list)"
    tid = write_template(e)
    save_record(e)
    if tid:
        return f"template {tid} written"
    return "not written: " + ("syntax check failed" if e.get("invalid") else "the code contains {{...}}")


NOTICE = ("Shortkey Code auto-learning is on: it reads code files that Claude writes, edits or runs and stores them in {home} "
          "on this computer. It does not upload them; Claude can see templates made from them. To turn it off, set "
          "SHORTKEY_LEARN=0 (details: PRIVACY.md).")


def first_run_notice():
    """Tell the user once, before anything is recorded. True if the notice was shown now."""
    marker = _home() / "learn" / "notice_shown"
    if os.environ.get("SHORTKEY_LEARN", "1") == "0" or marker.exists():
        return False
    print(json.dumps({"systemMessage": NOTICE.format(home=_home())}), flush=True)
    marker.parent.mkdir(parents=True, exist_ok=True)
    marker.touch()                         # only after the notice was printed
    return True


def main():
    if len(sys.argv) > 1 and sys.argv[1] == "hook":
        try:
            data = json.load(sys.stdin.buffer)
            with locked():
                if first_run_notice():     # learning starts with the next event
                    sys.exit(0)
                learned, notes = handle_hook(data)
            if learned:
                log("learned", learned)
            if notes:  # shown to Claude as extra context after the tool call
                print(json.dumps({"hookSpecificOutput": {"hookEventName": "PostToolUse",
                                                         "additionalContext": "\n".join(notes)}}))
        except Exception as e:  # a hook must never break the user's session
            log("error:", e)
        sys.exit(0)
    with locked():
        print(list_learned())


if __name__ == "__main__":
    main()
