#!/usr/bin/env python3
"""
Auto-learning: turn code that Claude writes or runs often into shortkey templates.

Claude Code calls this as a PostToolUse hook (see hooks/hooks.json):
    python3 learn.py hook      < hook JSON on stdin

For each code file written, edited or run:
  1. Split the code into literals (strings, numbers) and everything else.
  2. Fingerprint = the code with every literal blanked out.
  3. Count each fingerprint and keep the literal values seen in each variant.
  4. At SHORTKEY_LEARN_MIN sightings (default 3), write a template
     auto-<name>-<hash>.tpl. Literals that changed between variants (plus
     paths and URLs) become variables; the rest stay as they are. Each later
     sighting refreshes the template's defaults and variables.

Files that look like they contain secrets are never stored.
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
from pathlib import Path

def _home():
    return Path(os.environ.get("SHORTKEY_HOME", str(Path.home() / ".claude-shortkey")))


def _learn_file():
    return _home() / "learn" / "observed.json"


def _tpl_dir():
    return _home() / "templates"


def _min_seen():
    return int(os.environ.get("SHORTKEY_LEARN_MIN", "3"))

MAX_CHARS = 20000
MAX_VARIANTS = 8

EXT_LANG = {
    ".py": "python", ".js": "javascript", ".mjs": "javascript", ".cjs": "javascript",
    ".ts": "typescript", ".mts": "typescript", ".sh": "bash", ".bash": "bash", ".zsh": "bash",
    ".go": "go", ".rb": "ruby", ".php": "php", ".rs": "rust", ".java": "java", ".cs": "csharp",
    ".c": "c", ".cpp": "cpp", ".cc": "cpp", ".cxx": "cpp", ".ps1": "powershell", ".r": "r",
    ".lua": "lua", ".kts": "kotlin", ".p": "abl", ".dart": "dart",
}
SINGLE_QUOTE_STRINGS = {"python", "javascript", "typescript", "ruby", "php", "lua", "r", "bash", "powershell", "dart"}
HASH_COMMENTS = {"python", "ruby", "bash", "r", "powershell"}
SKIP_DIRS = ("/shortkey_out/", "/node_modules/", "/.git/", "/site-packages/", "/.venv/", "/target/", "/build/")
KEYWORDS = set("""and as assert async await break case catch class const continue def default defer del do elif else
enum except export extends false final finally fn for from func function go if impl import in interface is lambda
let loop match mod mut new nil none not null or package pass private pub public raise return self static struct super
switch this throw true try type use val var void while with yield int str float bool string char long double print
println printf echo then fi done esac local end require include std main args len""".split())
SECRET_VALUE = re.compile(r"(sk-[A-Za-z0-9_-]{16,}|ghp_[A-Za-z0-9]{20,}|gho_[A-Za-z0-9]{20,}|xox[abprs]-[A-Za-z0-9-]{10,}"
                          r"|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{30,}|-----BEGIN [A-Z ]*PRIVATE KEY-----)")
SECRET_NAME = re.compile(r"(password|passwd|secret|token|api_?key|apikey|private_?key|credential)", re.I)
PH = re.compile(r"\{\{\s*[A-Za-z_][A-Za-z0-9_]*\s*(?:\|\s*[a-z0-9]+\s*)?\}\}")


def log(*a):
    if os.environ.get("SHORTKEY_DEBUG"):
        print("[shortkey-learn]", *a, file=sys.stderr)


# ---------------------------------------------------------------- lexing

def lexer(lang):
    """Regex with groups: opaque (comments, multi-line/raw strings), str, num."""
    opaque = [r'"""[\s\S]*?"""', r"'''[\s\S]*?'''"]
    if lang in ("javascript", "typescript", "bash", "go"):
        opaque.append(r"`[^`]*`")                     # template literals, raw strings, $(...)
    if lang in HASH_COMMENTS:
        opaque.append(r"(?:(?<=\s)|^)#[^\n]*")
    if lang == "powershell":
        opaque.append(r"<#[\s\S]*?#>")
    if lang == "lua":
        opaque.append(r"--[^\n]*")
    if lang not in HASH_COMMENTS:
        opaque.append(r"//[^\n]*|/\*[\s\S]*?\*/")
    strs = [r'(?P<pre>\b[A-Za-z]{1,2})?"(?:[^"\\\n]|\\.)*"']
    if lang in SINGLE_QUOTE_STRINGS:
        strs.append(r"(?P<pre2>\b[A-Za-z]{1,2})?'(?:[^'\\\n]|\\.)*'")
    return re.compile("(?P<opaque>" + "|".join(opaque) + ")|(?P<str>" + "|".join(strs) + ")"
                      + r"|(?P<num>(?<![\w.])\d+(?:\.\d+)?(?![\w.]))", re.M)


def split_literals(code, lang):
    """-> (skeleton pieces, literals). literals: dicts with kind, text, value, usable."""
    pieces, lits, pos = [], [], 0
    for m in lexer(lang).finditer(code):
        if m.group("opaque") is not None:
            continue
        pieces.append(code[pos:m.start()])
        text = m.group(0)
        if m.group("num") is not None:
            lits.append({"kind": "num", "text": text, "value": text, "usable": True})
        else:
            prefix = m.group("pre") or m.group("pre2") or ""
            inner = text[len(prefix) + 1:-1]
            usable = not prefix and not re.search(r"[\\$`{}]|#\{", inner) and "\n" not in inner
            lits.append({"kind": "str", "text": text, "value": inner, "usable": usable})
        pos = m.end()
    pieces.append(code[pos:])
    return pieces, lits


def fingerprint(pieces, lang):
    skel = "\x00".join(re.sub(r"\s+", " ", p).strip() for p in pieces)
    return hashlib.sha256((lang + "\x01" + skel).encode()).hexdigest()[:16]


# ---------------------------------------------------------------- safety

def looks_secret(pieces, lits):
    for i, lit in enumerate(lits):
        if lit["kind"] != "str":
            continue
        v = lit["value"]
        if SECRET_VALUE.search(v):
            return True
        ctx = pieces[i][-40:]
        if SECRET_NAME.search(ctx) and len(v) >= 6:
            return True
        if len(v) >= 32 and re.fullmatch(r"[A-Za-z0-9+/=_-]+", v):
            classes = sum(bool(re.search(c, v)) for c in (r"[a-z]", r"[A-Z]", r"[0-9]"))
            entropy = -sum(c / len(v) * math.log2(c / len(v)) for c in Counter(v).values())
            if classes == 3 and entropy > 4.0:
                return True
    return False


# ---------------------------------------------------------------- storage

def load_db():
    try:
        return json.loads(_learn_file().read_text())
    except Exception:
        return {"seen": {}, "ignored": []}


def save_db(db):
    f = _learn_file()
    f.parent.mkdir(parents=True, exist_ok=True)
    tmp = f.with_suffix(".tmp")
    tmp.write_text(json.dumps(db))
    os.replace(tmp, f)


# ---------------------------------------------------------------- learning

def var_name(before, kind, used):
    m = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*(?::=|\+=|=|:)\s*$", before[-60:])
    if m:
        base = m.group(1)
    else:
        m = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*\(\s*(?:[^()]*,\s*)?$", before[-60:])
        base = (m.group(1) + "_arg") if m else ("text" if kind == "str" else "num")
    base = re.sub(r"([a-z])([A-Z])", r"\1_\2", base).lower().strip("_") or "value"
    if base in KEYWORDS:
        base += "_value"
    name, i = base, 2
    while name in used:
        name, i = f"{base}_{i}", i + 1
    used.add(name)
    return name


def worth_a_var(lit):
    v = lit["value"]
    return lit["kind"] == "str" and lit["usable"] and (
        "/" in v or v.startswith("http") or re.search(r"\.[A-Za-z0-9]{1,5}$", v) is not None)


def build_template(entry):
    lang, pieces, variants = entry["lang"], entry["pieces"], entry["variants"]
    latest = variants[-1]
    kinds, usable = entry["kinds"], entry["usable"]
    body, vars_, used = [], {}, set()
    for i, piece in enumerate(pieces[:-1]):
        body.append(piece)
        values = [v[i] for v in variants]
        lit = {"kind": kinds[i], "value": latest[i], "usable": usable[i]}
        varies = len(set(values)) > 1
        if usable[i] and (varies or worth_a_var(lit)) and not (kinds[i] == "num" and not varies):
            name = var_name("".join(body), kinds[i], used)
            if kinds[i] == "num":
                typ = "float" if any("." in x for x in values) else "int"
                vars_[name] = {"default": float(latest[i]) if typ == "float" else int(latest[i]), "type": typ}
                body.append("{{" + name + "}}")
            else:
                vars_[name] = {"default": latest[i]}
                body.append("{{" + name + "|q}}")
        else:
            body.append(entry["texts"][i])
    body.append(pieces[-1])
    code = "".join(body)
    stem = re.sub(r"[^a-z0-9]+", "-", entry["name"].lower()).strip("-")[:30] or "script"
    tid = f"auto-{stem}-{entry['fp'][:6]}"
    idents = Counter(w.lower() for w in re.findall(r"[A-Za-z_][A-Za-z0-9_]{2,}", "".join(pieces))
                     if w.lower() not in KEYWORDS)
    name_words = [w for w in re.split(r"[^a-z0-9]+", entry["name"].lower()) if len(w) > 2]
    tags = list(dict.fromkeys(name_words + [w for w, _ in idents.most_common(8)]))[:8] + ["learned"]
    first_comment = re.search(r"^\s*(?:#|//|--)\s*(.+)$", "".join(pieces), re.M)
    desc = (first_comment.group(1).strip()[:90] + " " if first_comment else "") + \
        f"(learned from {entry['name']}, seen {entry['count']}x)"
    header = {"id": tid, "lang": lang, "desc": desc, "tags": tags, "auto": True,
              "learned_from": entry["count"], "vars": vars_}
    return tid, json.dumps(header, indent=2, ensure_ascii=False) + "\n---\n" + code


def write_template(entry):
    tid, text = build_template(entry)
    if PH.search("".join(entry["pieces"])):
        return None  # source already contains {{...}}; it would clash with placeholders
    _tpl_dir().mkdir(parents=True, exist_ok=True)
    dest = _tpl_dir() / f"{tid}.tpl"
    if not dest.exists() or dest.read_text() != text:
        dest.write_text(text)
    entry["template"] = tid
    return tid


def observe(path, code, lang=None, now=None):
    """Record one sighting of `code`. Returns the template id if one was written."""
    if os.environ.get("SHORTKEY_LEARN", "1") == "0":
        return None
    p = str(path)
    lang = lang or EXT_LANG.get(Path(p).suffix.lower())
    if not lang or any(d in p.replace("\\", "/") for d in SKIP_DIRS):
        return None
    if len(code) > MAX_CHARS or sum(1 for line in code.splitlines() if line.strip()) < 5:
        return None
    pieces, lits = split_literals(code, lang)
    if looks_secret(pieces, lits):
        log("skip (looks like it holds a secret):", p)
        return None
    fp = fingerprint(pieces, lang)
    db = load_db()
    if fp in db["ignored"]:
        return None
    e = db["seen"].get(fp)
    values = [lit["value"] for lit in lits]
    if e is None:
        e = db["seen"][fp] = {"fp": fp, "lang": lang, "name": Path(p).stem, "count": 0, "variants": [],
                              "pieces": pieces, "kinds": [x["kind"] for x in lits],
                              "texts": [x["text"] for x in lits], "usable": [x["usable"] for x in lits],
                              "first": now or time.time()}
    e["count"] += 1
    e["last"] = now or time.time()
    e["pieces"], e["texts"] = pieces, [x["text"] for x in lits]   # keep newest formatting
    if values in e["variants"]:
        e["variants"].remove(values)
    e["variants"] = (e["variants"] + [values])[-MAX_VARIANTS:]
    tid = write_template(e) if e["count"] >= _min_seen() else None
    save_db(db)
    return tid


# ---------------------------------------------------------------- hook input

RUN_CMD = re.compile(r"(?:^|[;&|]\s*|\s)(?:python3?|py|node|tsx|bash|sh|zsh|ruby|php|Rscript|lua(?:5\.\d)?|pwsh"
                     r"|kotlin|dart(?:\s+run)?|go\s+run|java)\s+(?:-\S+\s+)*([^\s;&|<>]+\.[A-Za-z0-9]+)")


def _tracer():
    """shortkey.trace_code, imported lazily (shortkey imports this module)."""
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import shortkey
    return shortkey


def handle_hook(data):
    """Returns (learned template ids, messages for Claude)."""
    tool = data.get("tool_name", "")
    inp = data.get("tool_input") or {}
    cwd = Path(data.get("cwd") or os.getcwd())
    targets = []
    if tool in ("Write", "Edit", "MultiEdit", "NotebookEdit"):
        fp = inp.get("file_path") or inp.get("notebook_path")
        if fp:
            targets.append(Path(fp))
    elif tool == "Bash":
        for m in RUN_CMD.finditer(inp.get("command", "")):
            targets.append(Path(m.group(1)))
    learned, notes = [], []
    for t in targets:
        path = t if t.is_absolute() else cwd / t
        if any(d in str(path).replace("\\", "/") for d in SKIP_DIRS):
            continue
        try:
            code = path.read_text(encoding="utf-8")
        except (OSError, UnicodeDecodeError):
            continue
        lang = EXT_LANG.get(path.suffix.lower())
        if os.environ.get("SHORTKEY_LEARN", "1") != "0" and lang:
            try:
                sk = _tracer()
                hit = sk.trace_code(code, lang)
            except Exception as e:
                log("trace failed:", e)
                hit = None
            if hit and not hit["tpl"]["id"].startswith("auto-"):
                # already a template: do not learn a copy; tell Claude for next time
                tpl = hit["tpl"]
                if tool != "Bash":
                    sk.record_handwritten(tpl["id"])
                    call = json.dumps({"id": tpl["id"], "vars": hit["vars"]}, ensure_ascii=False)
                    notes.append(f"shortkey: {path.name} matches template {tpl['id']} ({hit['kind']}). "
                                 f"Next time call shortkey_run {call} instead of writing it "
                                 f"(saves ~{len(code) // 4} output tokens).")
                continue
        tid = observe(path, code)
        if tid:
            learned.append(tid)
    return learned, notes


# ---------------------------------------------------------------- tool helpers

def list_learned(limit=10):
    db = load_db()
    rows = sorted(db["seen"].values(), key=lambda e: -e["count"])
    out = []
    for e in rows[:limit]:
        state = f"template {e['template']}" if e.get("template") else f"candidate {e['count']}/{_min_seen()}"
        out.append(f"{e['fp']} [{e['lang']}] {e['name']} seen {e['count']}x -> {state}")
    return "\n".join(out) or "nothing observed yet"


def forget(key):
    db = load_db()
    for fp, e in list(db["seen"].items()):
        if key in (fp, e.get("template")):
            if e.get("template"):
                (_tpl_dir() / f"{e['template']}.tpl").unlink(missing_ok=True)
            del db["seen"][fp]
            db["ignored"].append(fp)
            save_db(db)
            return f"forgot {key}; this code shape will not be learned again"
    return f"nothing learned under '{key}'"


def promote(key):
    db = load_db()
    e = db["seen"].get(key)
    if not e:
        return f"no candidate '{key}' (see shortkey_learn list)"
    tid = write_template(e)
    save_db(db)
    return f"template {tid} written" if tid else "cannot template this code (it contains {{...}})"


def main():
    if len(sys.argv) > 1 and sys.argv[1] == "hook":
        try:
            learned, notes = handle_hook(json.load(sys.stdin))
            if learned:
                log("learned", learned)
            if notes:  # shown to Claude as extra context after the tool call
                print(json.dumps({"hookSpecificOutput": {"hookEventName": "PostToolUse",
                                                         "additionalContext": "\n".join(notes)}}))
        except Exception as e:  # a hook must never break the user's session
            log("error:", e)
        sys.exit(0)
    print(list_learned())


if __name__ == "__main__":
    main()
