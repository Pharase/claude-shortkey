#!/usr/bin/env python3
"""
Shortkey Code: an MCP server that saves Claude output tokens.

Instead of Claude writing a whole script, it sends a tiny request
(task + language), gets back a template id and its variable names,
then sends only the variable values. The server fills the template,
writes the file, runs it, and returns a short, truncated result.

Pure Python standard library. No pip install needed.
Protocol: MCP over stdio (newline-delimited JSON-RPC 2.0).
"""
import hashlib
import json
import locale
import os
import re
import shlex
import shutil
import signal
import subprocess
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

VERSION = "0.6.4"
ROOT = Path(__file__).resolve().parent.parent
BUILTIN_DIR = ROOT / "templates"
HOME = Path(os.environ.get("SHORTKEY_HOME", str(Path.home() / ".claude-shortkey")))
USER_TPL_DIR = HOME / "templates"
STATS_FILE = HOME / "stats.json"
MAX_OUT = int(os.environ.get("SHORTKEY_MAX_OUTPUT", "2000"))
RUN_TIMEOUT = int(os.environ.get("SHORTKEY_TIMEOUT", "60"))

# Template generation (optional): a local model writes new templates. No API keys: the plugin never reads one.
GEN_MODEL = os.environ.get("SHORTKEY_MODEL", "")
GEN_URL = os.environ.get("SHORTKEY_API_URL", "") or "http://localhost:11434/v1/chat/completions"

sys.path.insert(0, str(Path(__file__).resolve().parent))
import indexer  # noqa: E402
import learn  # noqa: E402

# Windows: programs we start do not look for other programs in the open project first (see learn.which)
os.environ.setdefault("NoDefaultCurrentDirectoryInExePath", "1")
os.environ.setdefault("PYTHONIOENCODING", "utf-8")       # Python programs print any language, also on Windows

LANG_ALIASES = indexer.LANG_ALIASES
# Each runner is a list of steps; each step is a command. "{file}" = source file.
# "a|b" in the program slot = first one installed. A step that is a list of commands
# = alternatives, first whose program is installed wins (fast runtimes first).
RUNNERS = {
    "python": [[sys.executable, "{file}"]],   # the Python running this server: "python3" may be a Store link on Windows
    "javascript": [[["bun", "{file}"], ["deno", "run", "-A", "{file}"], ["node", "{file}"]]],
    "typescript": [[["bun", "{file}"], ["deno", "run", "-A", "{file}"], ["tsx", "{file}"],
                    ["npx", "--yes", "tsx", "{file}"]]],
    "bash": [["bash", "{file}"]],
    "go": [["go", "run", "{file}"]],
    "ruby": [["ruby", "{file}"]],
    "php": [["php", "{file}"]],
    "csharp": [["dotnet", "run", "{file}", "--"]],
    "powershell": [["pwsh|powershell", "-NoProfile", "-NonInteractive", "-File", "{file}"]],
    "r": [["Rscript", "{file}"]],
    "lua": [["lua|lua5.4|lua5.3|luajit", "{file}"]],
    "kotlin": [["kotlin", "{file}"]],
    "abl": [["_progres", "-b", "-p", "{file}"]],
    "dart": [["dart", "run", "{file}"]],
    "flutter": [["flutter", "run", "-t", "{file}"]],
    "appsscript": [["clasp", "push"]],   # runs in Google's cloud: write into a clasp project, then push
}
# Compiled languages: build into {out}, cached in ~/.claude-shortkey/bin_cache/<sha256 of source>.
# A warm run skips the build entirely.
EXE = ".exe" if os.name == "nt" else ""
COMPILED = {
    "rust": {"build": [["rustc", "-O", "--edition", "2021", "{file}", "-o", "{out}/prog" + EXE]],
             "run": ["{out}/prog" + EXE]},
    "c": {"build": [["gcc|cc|clang", "-O2", "-std=c11", "{file}", "-o", "{out}/prog" + EXE, "-lm"]],
          "run": ["{out}/prog" + EXE]},
    "cpp": {"build": [["g++|c++|clang++", "-O2", "-std=c++17", "{file}", "-o", "{out}/prog" + EXE]],
            "run": ["{out}/prog" + EXE]},
    "java": {"build": [["javac", "-d", "{out}", "{file}"]],
             "run": ["java", "-cp", "{out}", "{main}"]},
}
BIN_CACHE_MAX = int(os.environ.get("SHORTKEY_BIN_CACHE_MAX", "200"))
EXT = {"python": "py", "javascript": "mjs", "typescript": "mts", "bash": "sh", "go": "go",
       "ruby": "rb", "php": "php", "rust": "rs", "java": "java", "csharp": "cs", "c": "c",
       "cpp": "cpp", "powershell": "ps1", "r": "R", "lua": "lua", "kotlin": "main.kts",
       "abl": "p", "dart": "dart", "flutter": "dart", "appsscript": "gs"}
NO_AUTORUN_LANGS = {"flutter", "appsscript"}  # apps that need a device/emulator, or Google's servers
# What to do with a written file that shortkey cannot run itself. {entry} = the template's "entry" function.
# A template's own "next_step" header replaces this (e.g. a web app is deployed, not run).
NEXT_STEP = {"appsscript": "Apps Script runs on Google's servers: `clasp push` from the clasp project, then run "
                           "{entry}() in the Apps Script editor. See docs/apps-script.md."}
# Languages whose file must sit inside a project folder to be deployed (the default out does not).
NEEDS_PROJECT_OUT = {"appsscript": "this file is in shortkey_out/, which `clasp push` does not upload: run again with "
                                   "cwd = the clasp project and out = a path in its rootDir, e.g. out=\"src/{id}.gs\""}

PH = re.compile(r"\{\{\s*([A-Za-z_][A-Za-z0-9_]*)\s*(?:\|\s*([a-z0-9]+)\s*)?\}\}")


def log(*a):
    print("[shortkey]", *a, file=sys.stderr, flush=True)


norm_lang = indexer.norm_lang


# ---------------------------------------------------------------- templates

def parse_template(text, source=""):
    """Template file = JSON header, a line with only '---', then the code body."""
    lines = text.splitlines(keepends=True)
    for i, line in enumerate(lines):
        if line.strip() == "---":
            header, body = "".join(lines[:i]), "".join(lines[i + 1:])
            break
    else:
        raise ValueError("template needs a JSON header, then a line '---', then code")
    meta = json.loads(header)
    for k in ("id", "lang"):
        if not meta.get(k):
            raise ValueError(f"template header is missing '{k}'")
    if not re.fullmatch(r"[a-z0-9][a-z0-9_-]{1,63}", meta["id"]):
        raise ValueError("id must be lowercase letters, digits, '-' or '_' (2-64 chars)")
    meta["lang"] = norm_lang(meta["lang"])
    meta.setdefault("desc", "")
    meta.setdefault("tags", [])
    vars_ = {}
    for name, spec in (meta.get("vars") or {}).items():
        vars_[name] = spec if isinstance(spec, dict) else {"default": spec}
    meta["vars"] = vars_
    used = {m.group(1) for m in PH.finditer(body)}
    undeclared = used - set(vars_)
    if undeclared:
        raise ValueError(f"placeholders not declared in vars: {sorted(undeclared)}")
    meta.setdefault("family", meta["id"].split("-", 1)[-1] if not meta["id"].startswith("auto-") else meta["id"])
    meta["body"] = body
    meta["source"] = source
    return meta


def template_dirs():
    dirs = [BUILTIN_DIR]
    extra = os.environ.get("SHORTKEY_TEMPLATES", "")
    dirs += [Path(p) for p in extra.split(os.pathsep) if p]
    dirs.append(USER_TPL_DIR)  # last wins: user templates override built-ins
    return dirs


_TPL = {"templates": None, "dir_sig": None, "file_sig": None, "checked": 0.0}
RELOAD_SECONDS = float(os.environ.get("SHORTKEY_RELOAD_SECONDS", "2"))


def _dir_sig():
    return tuple((str(d), d.stat().st_mtime_ns if d.is_dir() else 0) for d in template_dirs())


def _file_sig():
    return tuple(sorted((str(f), f.stat().st_mtime_ns) for d in template_dirs() if d.is_dir() for f in d.glob("*.tpl")))


def invalidate_templates():
    _TPL["templates"] = None


def load_templates():
    """All templates, kept in memory. Files are re-read only when one was added, removed
    or changed (checked with stat calls at most every SHORTKEY_RELOAD_SECONDS)."""
    now = time.monotonic()
    if _TPL["templates"] is not None:
        if now - _TPL["checked"] < RELOAD_SECONDS:
            return _TPL["templates"]
        _TPL["checked"] = now
        if _dir_sig() == _TPL["dir_sig"] and _file_sig() == _TPL["file_sig"]:
            return _TPL["templates"]
    out = {}
    for d in template_dirs():
        if not d.is_dir():
            continue
        for f in sorted(d.glob("*.tpl")):
            try:
                t = parse_template(f.read_text(encoding="utf-8"), str(f))
                out[t["id"]] = t
            except Exception as e:  # a broken template must not break the server
                log(f"skip {f}: {e}")
    _TPL.update(templates=out, dir_sig=_dir_sig(), file_sig=_file_sig(), checked=now)
    return out


_INDEX = {"templates": None, "index": None}


def get_index():
    """The search index, rebuilt only when the template set changes. Usage counts are
    updated in place (see add_stats), not by rebuilding."""
    tpls = load_templates()
    if _INDEX["templates"] is not tpls:
        searchable = {k: v for k, v in tpls.items() if not v.get("universal")}
        _INDEX["index"] = indexer.TemplateIndex(searchable, dict(load_stats().get("by_template", {})),
                                                min_score=float(os.environ.get("SHORTKEY_MIN_SCORE", "2.5")))
        _INDEX["templates"] = tpls
    return _INDEX["index"]


def var_sig(tpl):
    parts = []
    for name, spec in tpl["vars"].items():
        if "default" in spec:
            parts.append(f"{name}={json.dumps(spec['default'])}")
        else:
            parts.append(f"{name}*")  # * = required
    return ", ".join(parts) or "(none)"


_U4 = re.compile(r"(?<!\\)((?:\\\\)*)\\u([0-9a-fA-F]{4})")


def quote_for(lang, v):
    """A string literal for `v` that is valid (and not interpolated) in `lang`."""
    s = str(v)
    if lang == "bash":
        return shlex.quote(s)
    if lang == "powershell":                       # single quotes: no escapes, no $ expansion
        return "'" + s.replace("'", "''") + "'"
    if lang == "abl":                              # ~ is the escape char; { starts an include
        out = s.replace("~", "~~").replace('"', '~"').replace("\\", "~\\").replace("{", "~{")
        return '"' + out.replace("\n", "~n").replace("\t", "~t").replace("\r", "~r") + '"'
    if lang in ("rust", "lua", "php"):             # raw UTF-8; rewrite \uXXXX for control chars
        j = json.dumps(s, ensure_ascii=False)
        if lang == "php":
            return _U4.sub(lambda m: m.group(1) + "\\u{" + m.group(2) + "}", j).replace("$", "\\$")
        if lang == "rust":
            return _U4.sub(lambda m: m.group(1) + "\\u{" + m.group(2) + "}", j)
        return _U4.sub(lambda m: m.group(1) + "\\" + str(int(m.group(2), 16)).zfill(3), j)
    if lang in ("python", "go", "ruby", "c", "cpp", "r"):       # JSON writes an emoji as two halves; these need one code
        esc = "\\u{%x}" if lang == "ruby" else "\\U%08x"
        s = "".join(esc % ord(c) if ord(c) > 0xFFFF
                    else "\\%03o" % ord(c) if lang in ("c", "cpp") and ord(c) < 32 and c not in "\b\f\n\r\t"
                    else json.dumps(c)[1:-1] for c in s)
        return '"' + (s.replace("#", "\\#") if lang == "ruby" else s) + '"'
    j = json.dumps(s)
    if lang in ("kotlin", "dart", "flutter"):      # "$x" interpolates
        return j.replace("$", "\\$")
    return j                                       # JS/TS, Apps Script, Java, C#


def apply_filter(v, f, lang=""):
    s = v if isinstance(v, str) else json.dumps(v) if isinstance(v, (list, dict)) else str(v)
    if not f or f == "raw":
        return s
    if f == "q":        # string literal in the template's language
        return quote_for(lang, v)
    if f == "sh":       # shell-safe single argument
        return shlex.quote(str(v))
    if f == "json":     # value as a JSON literal (lists, objects, null)
        return json.dumps(v)
    if f == "jsonq":    # JSON text inside a string literal, for json.loads(...)
        return quote_for(lang, json.dumps(v))
    m = re.fullmatch(r"indent(\d+|tab)", f)
    if m:               # indent every line after the first, for multi-line code in a block
        pad = "\t" if m.group(1) == "tab" else " " * int(m.group(1))
        return s.replace("\n", "\n" + pad)
    if f == "upper":
        return s.upper()
    if f == "lower":
        return s.lower()
    if f == "snake":
        return re.sub(r"[^a-z0-9]+", "_", re.sub(r"([a-z])([A-Z])", r"\1_\2", s).lower()).strip("_")
    if f in ("pascal", "camel"):
        p = "".join(w.capitalize() for w in re.findall(r"[A-Za-z0-9]+", s))
        return p if f == "pascal" else p[:1].lower() + p[1:]
    raise ValueError(f"unknown filter '|{f}'")


def render(tpl, values):
    values = values or {}
    final, missing = {}, []
    for name, spec in tpl["vars"].items():
        if values.get(name) is not None:
            v = values[name]
        elif "default" in spec:
            v = spec["default"]
        else:
            missing.append(name)
            continue
        t = spec.get("type", "str")
        try:
            if t == "int":
                v = int(v)
            elif t == "float":
                v = float(v)
        except (TypeError, ValueError):
            raise ValueError(f"var '{name}' must be {t}, got {v!r}")
        final[name] = v
    if missing:
        raise ValueError(f"missing required vars: {', '.join(missing)}")
    unknown = sorted(set(values) - set(tpl["vars"]))
    code = PH.sub(lambda m: apply_filter(final[m.group(1)], m.group(2), tpl["lang"]), tpl["body"])
    tpl["_final"] = final  # used to fill {{var}} in the template's own run command
    return code, unknown


def _pick(step):
    """argv for one runner step, or (None, missing program)."""
    if step and isinstance(step[0], list):                 # alternatives
        order = step
        force = os.environ.get("SHORTKEY_JS_RUNTIME")    # e.g. node, bun, deno, tsx
        if force:
            order = sorted(step, key=lambda alt: alt[0] != force)
        for alt in order:
            if learn.which(alt[0]):
                return list(alt), None
        return None, " or ".join(alt[0] for alt in step)
    prog = step[0]
    if prog.startswith("{"):
        return list(step), None
    choices = prog.split("|")
    found = next((c for c in choices if learn.which(c)), None)
    return ([found] + list(step[1:]), None) if found else (None, choices[0])


def _exe(argv):
    """argv with the full program path. Windows searches System32 before PATH, so plain "bash" starts WSL, not Git Bash."""
    return [learn.which(argv[0]) or argv[0]] + argv[1:]


def _text(b):
    """Program output as text: UTF-8, or the system encoding for older Windows programs."""
    try:
        s = (b or b"").decode("utf-8")
    except UnicodeDecodeError:
        s = b.decode(locale.getpreferredencoding(False), errors="replace")
    return s.replace("\r\n", "\n")


def _run(argv, cwd, timeout):
    # PWD: Git Bash would take over our C:/ path from it, and tar reads "C:" as a computer name
    env = {k: v for k, v in os.environ.items() if k != "PWD" or os.name != "nt"}
    p = subprocess.Popen(_exe(argv), cwd=str(cwd), env=env, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                         stderr=subprocess.PIPE, start_new_session=True)
    try:
        out, err = p.communicate(timeout=timeout)
    except subprocess.TimeoutExpired:
        # stop the programs it started too (go run, npx): they keep the output open, and we would wait for them
        if os.name == "nt":
            subprocess.run([os.path.join(os.environ.get("SystemRoot", r"C:\Windows"), "System32", "taskkill.exe"), "/T", "/F", "/PID", str(p.pid)], capture_output=True)
        else:
            os.killpg(p.pid, signal.SIGKILL)
        try:
            out, _ = p.communicate(timeout=5)
        except subprocess.TimeoutExpired as e:
            out = e.stdout
        raise subprocess.TimeoutExpired(argv, timeout, output=out)
    return subprocess.CompletedProcess(argv, p.returncode, _text(out), _text(err))


def _fill(argv, tpl, path, extra=None):
    final = tpl.get("_final", {})
    out = []
    for a in argv:
        a = PH.sub(lambda m: apply_filter(final.get(m.group(1), ""), m.group(2), "bash"), a)
        a = a.replace("{file}", str(path)).replace("{dir}", str(path.parent))
        for k, v in (extra or {}).items():
            a = a.replace("{" + k + "}", v)
        out.append(a)
    return out


def java_main_class(code):
    m = re.search(r"class\s+(\w+)[^{]*\{(?:(?!\bclass\b)[\s\S])*?static\s+void\s+main\s*\(", code)
    return m.group(1) if m else "Main"


def _cache_dir(key):
    return HOME / "bin_cache" / key[:2] / key


def _evict_cache():
    root = HOME / "bin_cache"
    try:
        entries = [d for sub in root.iterdir() if sub.is_dir() for d in sub.iterdir() if d.is_dir()]
    except OSError:
        return
    if len(entries) <= BIN_CACHE_MAX:
        return
    entries.sort(key=lambda d: d.stat().st_mtime)
    for d in entries[: len(entries) - BIN_CACHE_MAX]:
        shutil.rmtree(d, ignore_errors=True)


def plan(tpl, path, code=None):
    """How to run a written template file.
    Returns dict(build=[argv...], run=argv, cache=(tmp_dir, final_dir) or None, cached=bool)
    or raises LookupError(missing program)."""
    lang = tpl["lang"]
    if lang in COMPILED and not tpl.get("run"):
        spec = COMPILED[lang]
        build = []
        for st in spec["build"]:
            argv, missing = _pick(st)
            if missing:
                raise LookupError(missing)
            build.append(argv)
        code = code if code is not None else path.read_text(encoding="utf-8")
        key = hashlib.sha256(json.dumps([lang, build, code]).encode()).hexdigest()
        final = _cache_dir(key)
        extra = {"main": java_main_class(code) if lang == "java" else ""}
        run = _fill(spec["run"], tpl, path, dict(extra, out=str(final)))
        if (final / ".ok").exists():
            os.utime(final)                                  # LRU
            return {"build": [], "run": run, "cache": None, "cached": True}
        tmp = final.parent / (key + f".tmp{os.getpid()}")
        return {"build": [_fill(b, tpl, path, dict(extra, out=str(tmp))) for b in build], "run": run,
                "cache": (tmp, final), "cached": False}
    raw = tpl.get("run") or RUNNERS.get(lang)
    if not raw:
        raise LookupError(f"a runner for {lang}")
    if isinstance(raw[0], str):
        raw = [raw]
    steps = []
    for st in raw:
        argv, missing = _pick(st)
        if missing:
            raise LookupError(missing)
        steps.append(_fill(argv, tpl, path))
    return {"build": steps[:-1], "run": steps[-1], "cache": None, "cached": False}


def prepare(tpl, path, code=None, timeout=RUN_TIMEOUT, cwd=None):
    """Build if needed (using the binary cache). Returns (run_argv, note) or (None, error_message)."""
    try:
        p = plan(tpl, path, code)
    except LookupError as e:
        return None, f"not run: '{e.args[0]}' is not installed"
    tmp_final = p["cache"]
    if tmp_final:
        shutil.rmtree(tmp_final[0], ignore_errors=True)
        tmp_final[0].mkdir(parents=True, exist_ok=True)
    for cmd in p["build"]:
        try:
            r = _run(cmd, cwd or path.parent, timeout)
        except subprocess.TimeoutExpired:
            return None, f"timeout after {timeout}s (build step)"
        if r.returncode != 0:
            if tmp_final:
                shutil.rmtree(tmp_final[0], ignore_errors=True)
            return None, f"build failed (exit {r.returncode})\n--- build output ---\n" + clip((r.stdout + r.stderr).rstrip())
    if tmp_final:
        tmp, final = tmp_final
        (tmp / ".ok").write_text("")
        try:
            os.replace(tmp, final)
        except OSError:                                       # another process won the race
            shutil.rmtree(tmp, ignore_errors=True)
        _evict_cache()
    return p["run"], ("cached build" if p["cached"] else "")


def resolve_steps(tpl, path):
    """Compatibility helper: (steps, missing). Compiled languages may include a cached build."""
    try:
        p = plan(tpl, path, path.read_text(encoding="utf-8") if path.exists() else "")
    except LookupError as e:
        return None, e.args[0]
    return p["build"] + [p["run"]], None


def clip(s, limit=MAX_OUT):
    if len(s) <= limit:
        return s
    head = int(limit * 0.6)
    tail = limit - head
    return s[:head] + f"\n...[{len(s) - limit} chars cut]...\n" + s[-tail:]


# ---------------------------------------------------------------- stats

HANDWRITTEN_FILE = HOME / "learn" / "handwritten.json"


def load_stats():
    return learn.read_json(STATS_FILE, {"runs": 0, "chars_saved": 0, "by_template": {}})


def add_stats(tpl_id, chars_saved):
    try:
        with learn.locked():                 # other Claude windows count in the same file
            st = load_stats()
            st["runs"] += 1
            st["chars_saved"] += max(0, chars_saved)
            st["by_template"][tpl_id] = st["by_template"].get(tpl_id, 0) + 1
            learn.write_json(STATS_FILE, st)
        if _INDEX["index"] is not None:      # usage boost without rebuilding the index
            _INDEX["index"].usage[tpl_id] = st["by_template"][tpl_id]
    except OSError as e:
        log("stats not saved:", e)


# ---------------------------------------------------------------- tools

def t_find(args):
    task = args.get("task", "")
    lang = norm_lang(args.get("lang", ""))
    hits = get_index().search(task, lang, top_k=int(args.get("limit", 3)))
    if lang and (not hits or all(note for _, _, note in hits)):
        tpls = load_templates()
        if universal_for(lang, tpls):
            ref = hits[0][1]["id"] if hits else None
            return universal_hint(lang, tpls, f"no '{task}' template in {lang}", port_from=ref)
    if not hits:
        return (f"no template for '{task}'" + (f" in {lang}" if lang else "") +
                ". Options: shortkey_generate, or write the code yourself and shortkey_save it "
                "if it will be reused.")
    lines = [f"{t['id']} [{t['lang']}] {t['desc']} | vars: {var_sig(t)}"
             + (" | app: written, not auto-run" if t["lang"] in NO_AUTORUN_LANGS
                else " | server: not auto-run" if not t.get("autorun", True) else "")
             + (" | untested: review before relying on it" if t.get("untested") else "")
             + (f" | {note}" if note else "")
             for _, t, note in hits]
    return "\n".join(lines) + "\n(* = required. Call shortkey_run with id + only the vars you change.)"


# ---------------------------------------------------------------- approval of learned templates
# Learned templates hold code nobody chose to save, so the user (not Claude) approves each one before it first runs.

APPROVED_FILE = HOME / "approved.json"


def _tpl_hash(tpl):
    return hashlib.sha256(json.dumps([tpl["body"], tpl["vars"], tpl["lang"], tpl.get("run"), tpl.get("run_args")]).encode()).hexdigest()


def _approvals():
    return learn.read_json(APPROVED_FILE, {})


def needs_approval(tpl):
    """True for a learned template whose exact current code the user has not approved."""
    return tpl["id"].startswith("auto-") and _approvals().get(tpl["id"]) != _tpl_hash(tpl)


def approve(tpl):
    with learn.locked():                 # another process may be approving a different template
        learn.write_json(APPROVED_FILE, dict(_approvals(), **{tpl["id"]: _tpl_hash(tpl)}))


def _visible(code):
    """Code for a prompt: control and invisible characters must not hide or fake anything."""
    return "".join(c if c.isprintable() or c in "\n\t" else "?" for c in code)


def refusal(tpl, code):
    """None if this template may be used now (asks the user if needed), else the reason for Claude."""
    if not needs_approval(tpl):
        return None
    answer = ask_user(_visible(f"Use the learned template {tpl['id']} for the first time? It was made from code that was "
                               f"written or run repeatedly on this computer. Its full code:\n\n{code}"))
    if answer:
        approve(tpl)
        return None
    if answer is None:
        return (f"not run: {tpl['id']} is a learned template that the user has not approved, and this client cannot ask. "
                f"Tell the user to review and approve it in their own terminal: "
                f"python3 {shlex.quote(str(Path(__file__).resolve()))} approve {tpl['id']}")
    return f"not run: the user did not approve the learned template {tpl['id']}. Do not run this code another way."


def approve_in_terminal(tid):
    tpl = load_templates().get(tid)
    if not tpl:
        sys.exit(f"unknown template '{tid}'")
    if not sys.stdin.isatty():
        sys.exit("run this in a terminal: approving needs a person")
    print(_visible(tpl["body"]))
    if input(f"Allow {tid} to run? [y/N] ").strip().lower() == "y":
        approve(tpl)
        print("approved")


def _made_by(tpl, path):
    """True if the file is this template's output (only values may differ), so running it again may replace it."""
    try:
        hit = trace_code(path.read_text(encoding="utf-8"), tpl["lang"], {tpl["id"]: tpl})
    except (OSError, ValueError):
        return False
    return bool(hit) and hit["kind"] == "exact"


def t_run(args):
    tpls = load_templates()
    tid = args.get("id") or args.get("template_id")
    if tid not in tpls:
        raise ValueError(f"unknown template '{tid}'. Use shortkey_find.")
    tpl = tpls[tid]
    values = args.get("vars") or {}
    to = norm_lang(args.get("to_lang", ""))
    note = ""
    if to and to != tpl["lang"]:
        target = family_members(tpl["family"], tpls).get(to)
        if not target:
            return universal_hint(to, tpls, f"no {tpl['family']} template in {to}", port_from=tid)
        dropped = sorted(set(values) - set(target["vars"]))
        values = {k: v for k, v in values.items() if k in target["vars"]}
        note = f"converted {tid} -> {target['id']}" + (f" (no equivalent for: {', '.join(dropped)})" if dropped else "")
        tpl, tid = target, target["id"]
    code, unknown = render(tpl, values)
    refused = refusal(tpl, code)         # before anything is written or a start command is returned
    if refused:
        return refused

    cwd = Path(args.get("cwd") or os.getcwd()).expanduser()
    out = args.get("out") or f"shortkey_out/{tid}.{EXT.get(tpl['lang'], 'txt')}"
    path = Path(out).expanduser()
    if not path.is_absolute():
        path = cwd / path
    if args.get("out") and path.exists() and not args.get("overwrite") and not _made_by(tpl, path):
        raise ValueError(f"{path} already exists, nothing was written. Use another `out`, or overwrite=true to replace it")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(code.encode("utf-8"))     # not write_text: Windows line endings break scripts on Linux
    if tpl["lang"] == "bash":
        path.chmod(0o755)

    request_chars = len(json.dumps(values)) + len(tid)
    add_stats(tid, len(code) - request_chars)
    msg = ([note] if note else []) + [
        f"wrote {path} ({len(code)} chars; ~{max(0, len(code) - request_chars) // 4} tokens not written by Claude)"]
    if unknown:
        msg.append(f"warning: ignored unknown vars {unknown}")
    if args.get("show_code"):
        msg.append("--- code ---\n" + code)

    should_run = args.get("run")
    if should_run is None:
        should_run = tpl.get("autorun", tpl["lang"] not in NO_AUTORUN_LANGS)
    extra = [str(a) for a in tpl.get("run_args", [])] + [str(a) for a in args.get("args", [])]
    if not should_run:
        if tpl["lang"] in NEEDS_PROJECT_OUT and not args.get("out"):
            msg.append("note: " + NEEDS_PROJECT_OUT[tpl["lang"]].format(id=tid))
        step = tpl.get("next_step") or NEXT_STEP.get(tpl["lang"])
        if step:
            msg.append(step.format(entry=tpl.get("entry", "main")))
        try:
            p = plan(tpl, path, code)
        except LookupError as e:
            msg.append(f"not written to run: '{e.args[0]}' is not installed")
            return "\n".join(msg)
        steps = p["build"] + [p["run"] + extra]
        msg.append("not run. start with: " + " && ".join(" ".join(shlex.quote(a) for a in st) for st in steps))
        return "\n".join(msg)

    timeout = int(args.get("timeout", RUN_TIMEOUT))
    t0 = time.time()
    cmd, note = prepare(tpl, path, code, timeout, cwd)
    if cmd is None:
        msg.append(note)
        return "\n".join(msg)
    try:
        p = _run(cmd + extra, cwd, timeout)
    except subprocess.TimeoutExpired as e:
        out_s = _text(e.stdout)
        msg.append(f"timeout after {timeout}s")
        if out_s:
            msg.append("--- stdout ---\n" + clip(out_s))
        return "\n".join(msg)
    msg.append(f"exit {p.returncode} in {time.time() - t0:.1f}s" + (f" ({note})" if note else ""))
    if p.stdout.strip():
        msg.append("--- stdout ---\n" + clip(p.stdout.rstrip()))
    if p.stderr.strip():
        msg.append("--- stderr ---\n" + clip(p.stderr.rstrip(), MAX_OUT // 2))
    return "\n".join(msg)


def t_show(args):
    tpls = load_templates()
    tid = args.get("id")
    if tid not in tpls:
        raise ValueError(f"unknown template '{tid}'")
    t = tpls[tid]
    src = f"\nsource: {t['source_url']} ({t.get('license', '?')})" if t.get("source_url") else ""
    return f"{t['id']} [{t['lang']}] {t['desc']}\nvars: {var_sig(t)}{src}\n---\n{t['body']}"


def save_template_text(text, overwrite=False):
    tpl = parse_template(text)
    USER_TPL_DIR.mkdir(parents=True, exist_ok=True)
    dest = USER_TPL_DIR / f"{tpl['id']}.tpl"
    if dest.exists() and not overwrite:
        raise ValueError(f"template '{tpl['id']}' already exists (set overwrite=true)")
    tmp = dest.with_suffix(".tmp")
    tmp.write_text(text if text.endswith("\n") else text + "\n", encoding="utf-8")
    os.replace(tmp, dest)
    invalidate_templates()
    return tpl, dest


def tag_hint(tpl):
    n = len(tpl.get("tags", []))
    if n < 5:
        return (f" | note: only {n} tags; add 5-8 (verbs like fetch/parse, nouns like csv/folder, "
                "formats like json) so shortkey_find can match it")
    return ""


def t_save(args):
    tpl, dest = save_template_text(args.get("template", ""), bool(args.get("overwrite")))
    return f"saved {tpl['id']} [{tpl['lang']}] -> {dest} | vars: {var_sig(tpl)}" + tag_hint(tpl)


GEN_PROMPT = """You write ONE reusable code template. Follow the format exactly.
Task: {task}
Language: {lang}

FORMAT (nothing before or after it, no markdown fences, no explanations):
line 1..n: one JSON object with exactly these keys:
  "id": lowercase words joined by dashes, starting with "gen-"
  "lang": "{lang}"
  "desc": one sentence saying what the program does
  "tags": 5 to 8 lowercase search words (verbs like fetch, parse, convert; nouns like csv, folder; formats like json)
  "vars": object; each key is a variable name, each value is {{"default": <value>, "desc": "<what it is>"}}
          and add "type": "int" for whole numbers
then a line with only: ---
then the complete program.

RULES for the program:
- Standard library only. It must run as is with the default values.
- Every value a user may change (file paths, URLs, names, numbers) is a placeholder:
  {{{{name|q}}}} inserts a quoted string literal (do NOT add quotes around it),
  {{{{name}}}} inserts a number (that var needs "type": "int").
- Every placeholder name must be a key in "vars", and every key in "vars" must be used.
- Print a short result to stdout.

EXAMPLE (task: count lines in a file, language: python):
{{"id": "gen-count-lines", "lang": "python", "desc": "Count the lines of a text file",
 "tags": ["count", "lines", "file", "text", "read"],
 "vars": {{"path": {{"default": "input.txt", "desc": "file to read"}}}}}}
---
with open({{{{path|q}}}}, encoding="utf-8") as f:
    print(sum(1 for _ in f), "lines")
"""


def validate_generated(raw):
    """Guardrails for small models: format, declared/used vars, defaults, tags, syntax."""
    tpl = parse_template(raw)
    used = {m.group(1) for m in PH.finditer(tpl["body"])}
    problems = []
    unused = sorted(set(tpl["vars"]) - used)
    if unused:
        problems.append(f"vars declared but never used: {unused}")
    missing = [n for n, sp in tpl["vars"].items() if "default" not in sp]
    if missing:
        problems.append(f"vars without a default: {missing}")
    if not 5 <= len(tpl.get("tags", [])) <= 8:
        problems.append(f"need 5-8 tags, got {len(tpl.get('tags', []))}")
    if not problems:
        code, _ = render(tpl, {})
        if not learn.syntax_ok(code, tpl["lang"]):
            problems.append("the program has a syntax error")
    if problems:
        raise ValueError("; ".join(problems))
    return tpl


def call_model(prompt):
    """Ask an OpenAI-compatible endpoint that needs no key, e.g. Ollama or LM Studio."""
    if not GEN_MODEL:
        raise RuntimeError("template generation is not set up: set SHORTKEY_MODEL to a local model (see README). "
                           "Or write the code yourself and call shortkey_save.")
    body = {"model": GEN_MODEL, "messages": [{"role": "user", "content": prompt}], "max_tokens": 2000,
            "temperature": 0}
    headers = {"content-type": "application/json"}
    req = urllib.request.Request(GEN_URL, data=json.dumps(body).encode(), headers=headers, method="POST")
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            resp = json.load(r)
    except urllib.error.HTTPError as e:
        raise RuntimeError(f"model API error {e.code}: {e.read().decode(errors='replace')[:300]}")
    return resp["choices"][0]["message"]["content"]


def clean_generated(text):
    text = text.strip()
    text = re.sub(r"^```[a-zA-Z]*\n", "", text)
    text = re.sub(r"\n```\s*$", "", text)
    # drop an inner code fence around the body, if the model added one
    if "\n---\n" in text:
        head, body = text.split("\n---\n", 1)
        body = re.sub(r"^\s*```[a-zA-Z]*\n", "", body)
        body = re.sub(r"\n```\s*$", "\n", body)
        text = head + "\n---\n" + body
    return text


def t_generate(args):
    task = args.get("task", "").strip()
    lang = norm_lang(args.get("lang", "python")) or "python"
    if not task:
        raise ValueError("task is required")
    prompt = GEN_PROMPT.format(task=task, lang=lang)
    error = None
    for attempt in range(2):            # one retry that tells the model what was wrong
        raw = clean_generated(call_model(prompt if not error else
                                         prompt + f"\n\nYour previous answer was rejected: {error}\n"
                                         "Answer again in exactly the FORMAT above."))
        try:
            tpl = validate_generated(raw)
            break
        except (ValueError, json.JSONDecodeError) as e:
            error = str(e)
    else:
        raise ValueError(f"the model did not produce a valid template (twice): {error}. Nothing was saved.")
    if args.get("save", True):
        tpl, dest = save_template_text(raw, overwrite=True)
        return f"generated + saved {tpl['id']} [{tpl['lang']}] {tpl['desc']} | vars: {var_sig(tpl)}" + tag_hint(tpl)
    return f"generated {tpl['id']} (not saved) | vars: {var_sig(tpl)}"


def t_stats(args):
    st = load_stats()
    hand = learn.read_json(HANDWRITTEN_FILE, {})
    top = sorted(st["by_template"].items(), key=lambda x: -x[1])[:5]
    return (f"runs: {st['runs']} | code chars Claude did not write: {st['chars_saved']} "
            f"(~{st['chars_saved'] // 4} output tokens)\n"
            f"templates available: {len(load_templates())}\n"
            "top: " + (", ".join(f"{k}×{v}" for k, v in top) or "-")
            + ("\nwritten by hand although a template existed: "
               + ", ".join(f"{k}×{v}" for k, v in sorted(hand.items(), key=lambda x: -x[1])[:5])
               if hand else ""))


TOOLS = [
    {"name": "shortkey_find",
     "description": "Find a ready code template for a small task. Send a few words + language; get ids and var names. Use before writing common scripts.",
     "inputSchema": {"type": "object", "properties": {
         "task": {"type": "string", "description": "2-6 words, e.g. 'csv summary'"},
         "lang": {"type": "string", "description": "python, js, ts, bash, go, rust, java, c#, c, cpp, ruby, php, powershell, r, lua, kotlin, dart, flutter, abl, apps-script (gs)"},
         "limit": {"type": "integer", "default": 3}}, "required": ["task"]},
     "fn": t_find},
    {"name": "shortkey_run",
     "description": "Fill a template with vars, write the file, run it, return short output. Send only vars you change.",
     "inputSchema": {"type": "object", "properties": {
         "id": {"type": "string"},
         "vars": {"type": "object", "description": "var name -> value"},
         "out": {"type": "string", "description": "file path (default shortkey_out/<id>.<ext>)"},
         "overwrite": {"type": "boolean", "description": "replace an existing `out` file"},
         "cwd": {"type": "string", "description": "working dir (default server cwd)"},
         "run": {"type": "boolean", "description": "default: true unless template is a server"},
         "args": {"type": "array", "items": {"type": "string"}},
         "to_lang": {"type": "string", "description": "run the same task's template in another language"},
         "timeout": {"type": "integer"},
         "show_code": {"type": "boolean", "default": False}}, "required": ["id"]},
     "fn": t_run},
    {"name": "shortkey_show",
     "description": "Show a template's code. Costs tokens; use only if you must change logic.",
     "inputSchema": {"type": "object", "properties": {"id": {"type": "string"}}, "required": ["id"]},
     "fn": t_show},
    {"name": "shortkey_save",
     "description": "Save code you wrote as a reusable template: JSON header (id, lang, desc, 5-8 tags, vars), line '---', code with {{var}} / {{var|q}} placeholders.",
     "inputSchema": {"type": "object", "properties": {
         "template": {"type": "string"}, "overwrite": {"type": "boolean", "default": False}},
         "required": ["template"]},
     "fn": t_save},
    {"name": "shortkey_generate",
     "description": "Have a local model write and save a new template when shortkey_find has no match.",
     "inputSchema": {"type": "object", "properties": {
         "task": {"type": "string"}, "lang": {"type": "string"},
         "save": {"type": "boolean", "default": True}}, "required": ["task", "lang"]},
     "fn": t_generate},
    {"name": "shortkey_stats",
     "description": "Show how many output tokens shortkey has saved.",
     "inputSchema": {"type": "object", "properties": {}},
     "fn": t_stats},
]
# ---------------------------------------------------------------- trace / families

def unquote_for(lang, lit):
    """Inverse of quote_for: the value of a string literal written in `lang`."""
    if lang == "powershell":
        return lit[1:-1].replace("''", "'")
    if lang == "bash":
        parts = shlex.split(lit)
        return parts[0] if parts else ""
    if lang == "abl":
        inner, out, i = lit[1:-1], [], 0
        while i < len(inner):
            if inner[i] == "~" and i + 1 < len(inner):
                out.append({"n": "\n", "t": "\t", "r": "\r"}.get(inner[i + 1], inner[i + 1]))
                i += 2
            else:
                out.append(inner[i])
                i += 1
        return "".join(out)
    t = lit
    if lang in ("php", "kotlin", "dart", "flutter"):
        t = re.sub(r"(?<!\\)((?:\\\\)*)\\\$", lambda m: m.group(1) + "$", t)
    if lang == "ruby":
        t = re.sub(r"(?<!\\)((?:\\\\)*)\\#", lambda m: m.group(1) + "#", t)
    if lang in ("rust", "php", "ruby"):
        t = re.sub(r"(?<!\\)((?:\\\\)*)\\u\{([0-9a-fA-F]+)\}",
                   lambda m: m.group(1) + json.dumps(chr(int(m.group(2), 16)))[1:-1], t)
    if lang in ("python", "go", "c", "cpp", "r"):
        t = re.sub(r"(?<!\\)((?:\\\\)*)\\U([0-9a-fA-F]{8})",
                   lambda m: m.group(1) + json.dumps(chr(int(m.group(2), 16)))[1:-1], t)
    if lang in ("c", "cpp"):
        t = re.sub(r"(?<!\\)((?:\\\\)*)\\([0-7]{3})", lambda m: m.group(1) + "\\u%04x" % int(m.group(2), 8), t)
    if lang == "lua":
        t = re.sub(r"(?<!\\)((?:\\\\)*)\\(\d{3})", lambda m: m.group(1) + "\\u%04x" % int(m.group(2)), t)
    return json.loads(t)


def _literal_re(lang, filt, vtype):
    if filt in ("q", "jsonq"):
        if lang == "powershell":
            return r"'(?:[^']|'')*'"
        if lang == "bash":
            filt = "sh"
        elif lang == "abl":
            return r'"(?:[^"~]|~.)*"'
        else:
            return r'"(?:[^"\\]|\\.)*"'
    if filt == "sh":
        return r"""(?:'[^']*'(?:"'"'[^']*')*|[\w@%+=:,./-]+)"""
    if filt == "json":
        return r'(?:null|true|false|-?\d[\d.eE+-]*|"(?:[^"\\]|\\.)*"|\[[^\n]*?\]|\{[^\n]*?\})'
    if vtype == "int":
        return r"-?\d+"
    if vtype == "float":
        return r"-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?"
    return r"[^\n]+?"


def _trace_pattern(tpl):
    """Compile the template body into a regex whose groups capture each placeholder."""
    if "_trace_re" in tpl:
        return tpl["_trace_re"], tpl["_trace_groups"]
    body, out, groups, seen, pos = tpl["body"].strip(), [], [], {}, 0

    def lit(text):
        return "".join(r"\s+" if t.isspace() else re.escape(t) for t in re.split(r"(\s+)", text) if t)

    for m in PH.finditer(body):
        out.append(lit(body[pos:m.start()]))
        name, filt = m.group(1), m.group(2) or ""
        key = (name, filt)
        if key in seen:
            out.append(f"(?P={seen[key]})")
        else:
            g = f"g{len(groups)}"
            seen[key] = g
            groups.append((g, name, filt))
            out.append(f"(?P<{g}>{_literal_re(tpl['lang'], filt, tpl['vars'][name].get('type'))})")
        pos = m.end()
    out.append(lit(body[pos:]))
    rx = re.compile(r"\s*" + "".join(out) + r"\s*", re.S)
    tpl["_trace_re"], tpl["_trace_groups"] = rx, groups
    return rx, groups


def _decode(tpl, filt, name, raw):
    vtype = tpl["vars"][name].get("type")
    if filt == "q":
        return unquote_for(tpl["lang"], raw)
    if filt == "sh":
        return unquote_for("bash", raw)
    if filt == "jsonq":
        return json.loads(unquote_for(tpl["lang"], raw))
    if filt == "json":
        return json.loads(raw)
    if vtype == "int":
        return int(raw)
    if vtype == "float":
        return float(raw)
    return raw


def _skeleton(code, lang):
    pieces, _ = learn.split_literals(code, lang)
    return re.findall(r"[A-Za-z_]\w*|[^\sA-Za-z_\w]", " ".join(pieces))


def trace_code(code, lang="", templates=None):
    """Find which template `code` came from.
    Returns None or {"tpl", "kind": "exact"|"edited", "vars", "similarity"}."""
    templates = templates if templates is not None else load_templates()
    lang = norm_lang(lang)
    cands = [t for t in templates.values() if not t.get("universal") and (not lang or t["lang"] == lang)]
    for t in cands:
        rx, groups = _trace_pattern(t)
        m = rx.fullmatch(code)
        if not m:
            continue
        try:
            values = {}
            for g, name, filt in groups:
                values.setdefault(name, _decode(t, filt, name, m.group(g)))
        except (ValueError, KeyError):
            continue
        return {"tpl": t, "kind": "exact", "vars": values, "similarity": 1.0}
    # edited code: compare token skeletons (literals removed)
    import difflib
    best, best_r, mine = None, 0.0, {}
    for t in cands:
        if t["lang"] not in mine:
            mine[t["lang"]] = _skeleton(code, t["lang"])
        try:
            ref, _ = render(t, {})
        except ValueError:
            continue
        a, b = mine[t["lang"]], _skeleton(ref, t["lang"])
        if not a or not b or min(len(a), len(b)) / max(len(a), len(b)) < 0.6:
            continue
        r = difflib.SequenceMatcher(None, a, b, autojunk=False).ratio()
        if r > best_r:
            best, best_r = t, r
    if best and best_r >= float(os.environ.get("SHORTKEY_TRACE_MIN", "0.8")):
        return {"tpl": best, "kind": "edited", "vars": {}, "similarity": round(best_r, 3)}
    return None


def family_members(family, templates=None):
    templates = templates if templates is not None else load_templates()
    return {t["lang"]: t for t in templates.values() if t.get("family") == family and not t.get("universal")}


def universal_for(lang, templates=None):
    templates = templates if templates is not None else load_templates()
    return next((t for t in templates.values() if t.get("universal") and t["lang"] == norm_lang(lang)), None)


def universal_hint(lang, templates, reason, port_from=None):
    u = universal_for(lang, templates)
    if not u:
        return f"{reason}. No universal template for {lang} either; write the code yourself."
    msg = (f"{reason}. Use the universal {lang} skeleton instead: {u['id']} | vars: {var_sig(u)}\n"
           f"Send only `body` (the core logic; {u.get('body_scope', '`args` holds the command-line arguments')}); "
           f"`imports` and `helpers` are optional. Boilerplate is already there.")
    if port_from:
        msg += f"\nLogic to port: shortkey_show {port_from}"
    return msg


def t_trace(args):
    templates = load_templates()
    code, lang = args.get("code"), args.get("lang", "")
    if not code and args.get("path"):
        p = Path(args["path"]).expanduser()
        if not p.is_absolute():
            p = Path(args.get("cwd") or os.getcwd()) / p
        code = p.read_text(encoding="utf-8")
        lang = lang or learn.EXT_LANG.get(p.suffix.lower(), "")
        if p.name.endswith(".main.kts"):
            lang = lang or "kotlin"
    if not code:
        raise ValueError("send code or path")
    hit = trace_code(code, lang, templates)
    to = norm_lang(args.get("to_lang", ""))
    if not hit:
        msg = "no matching template" + (f" in {norm_lang(lang)}" if lang else "")
        if to:
            return universal_hint(to, templates, msg)
        return msg + ". If this code will come back, shortkey_save it as a template."
    t = hit["tpl"]
    sib = family_members(t["family"], templates)
    vals = ", ".join(f"{k}={json.dumps(v, ensure_ascii=False)}" for k, v in hit["vars"].items())
    lines = [f"match: {t['id']} [{t['lang']}] family {t['family']} "
             + ("(exact)" if hit["kind"] == "exact" else f"(edited, similarity {hit['similarity']})")]
    if vals:
        lines.append(f"vars: {vals}")
    lines.append("same family in: " + (", ".join(sorted(l for l in sib if l != t["lang"])) or "no other language"))
    if to:
        target = sib.get(to)
        if target:
            keep = {k: v for k, v in hit["vars"].items() if k in target["vars"]}
            dropped = sorted(set(hit["vars"]) - set(keep))
            lines.append(f"to {to}: shortkey_run " + json.dumps({"id": target["id"], "vars": keep}, ensure_ascii=False)
                         + (f"  (no equivalent for: {', '.join(dropped)})" if dropped else ""))
        else:
            lines.append(universal_hint(to, templates, f"no {t['family']} template in {to}", port_from=t["id"]))
    return "\n".join(lines)


def t_learn(args):
    action = args.get("action", "list")
    if action == "list":
        with learn.locked():
            return learn.list_learned(int(args.get("limit", 10)))
    invalidate_templates()
    if action == "forget":
        with learn.locked():
            return learn.forget(args.get("id", ""))
    if action == "promote":
        with learn.locked():
            return learn.promote(args.get("id", ""))
    raise ValueError("action must be list, forget or promote")


TOOLS.append(
    {"name": "shortkey_trace",
     "description": "Trace code (or a file) back to its template: id, family, filled-in vars, other languages. With to_lang: the call to convert it.",
     "inputSchema": {"type": "object", "properties": {
         "code": {"type": "string"}, "path": {"type": "string"}, "cwd": {"type": "string"},
         "lang": {"type": "string"}, "to_lang": {"type": "string"}}},
     "fn": t_trace})
TOOLS.append(
    {"name": "shortkey_learn",
     "description": "Templates learned from code you write/run often. list | forget <id> | promote <fingerprint>.",
     "inputSchema": {"type": "object", "properties": {
         "action": {"type": "string", "enum": ["list", "forget", "promote"]},
         "id": {"type": "string"}}, "required": ["action"]},
     "fn": t_learn})
TOOL_MAP = {t["name"]: t for t in TOOLS}


# ---------------------------------------------------------------- MCP stdio

def send(obj):
    sys.stdout.write(json.dumps(obj) + "\n")
    sys.stdout.flush()


_SESSION = {"can_ask": False, "request": None, "asked": 0}
_WAITING = []                            # messages that arrived while the user was being asked


def ask_user(message):
    """Ask through the client's own dialog (MCP elicitation). True / False, or None if the client cannot ask."""
    if not _SESSION["can_ask"]:
        return None
    _SESSION["asked"] += 1
    ask_id = f"ask-{_SESSION['asked']}"
    send({"jsonrpc": "2.0", "id": ask_id, "method": "elicitation/create",
          "params": {"message": message, "requestedSchema": {"type": "object", "properties": {}}}})
    for m in _INBOX:
        if m.get("id") == ask_id and "method" not in m:
            return (m.get("result") or {}).get("action") == "accept"
        if m.get("method") == "notifications/cancelled":
            cancelled = (m.get("params") or {}).get("requestId")
            if cancelled == _SESSION["request"]:
                return False             # the user stopped the tool call
            _WAITING[:] = [w for w in _WAITING if w.get("id") != cancelled]
        elif m.get("method") == "ping":
            handle(m)
        else:
            _WAITING.append(m)
    return False


def handle(msg):
    mid = msg.get("id")
    method = msg.get("method")
    params = msg.get("params") or {}
    if mid is None or method is None:  # notification, or a late answer to a cancelled question: no reply
        return
    if method == "initialize":
        asks = (params.get("capabilities") or {}).get("elicitation")
        _SESSION["can_ask"] = asks is not None and (not asks or "form" in asks)      # {} means form
        result = {"protocolVersion": params.get("protocolVersion", "2025-06-18"),
                  "capabilities": {"tools": {"listChanged": False}},
                  "serverInfo": {"name": "shortkey-code", "version": VERSION}}
    elif method == "ping":
        result = {}
    elif method == "tools/list":
        result = {"tools": [{k: v for k, v in t.items() if k != "fn"} for t in TOOLS]}
    elif method == "tools/call":
        tool = TOOL_MAP.get(params.get("name"))
        if not tool:
            send({"jsonrpc": "2.0", "id": mid, "error": {"code": -32602, "message": f"unknown tool {params.get('name')}"}})
            return
        _SESSION["request"] = mid
        try:
            text, err = tool["fn"](params.get("arguments") or {}), False
        except Exception as e:
            text, err = f"error: {e}", True
        result = {"content": [{"type": "text", "text": text}], "isError": err}
    elif method in ("resources/list", "prompts/list"):
        result = {method.split("/")[0]: []}
    else:
        send({"jsonrpc": "2.0", "id": mid, "error": {"code": -32601, "message": f"method not found: {method}"}})
        return
    send({"jsonrpc": "2.0", "id": mid, "result": result})


def read_messages():
    for line in sys.stdin.buffer:        # bytes: MCP is UTF-8, the Windows default is not
        line = line.strip()
        if not line:
            continue
        try:
            msg = json.loads(line)
        except ValueError:               # bad JSON or bad UTF-8
            send({"jsonrpc": "2.0", "id": None, "error": {"code": -32700, "message": "parse error"}})
            continue
        yield from (msg if isinstance(msg, list) else [msg])


_INBOX = read_messages()                 # one reader for main() and ask_user(), so no message is lost


def main():
    if sys.argv[1:2] == ["approve"] and len(sys.argv) == 3:
        return approve_in_terminal(sys.argv[2])
    log(f"v{VERSION} ready; {len(load_templates())} templates")
    for first in _INBOX:
        _WAITING.append(first)
        while _WAITING:
            m = _WAITING.pop(0)
            try:
                handle(m)
            except Exception as e:
                log("internal error:", e)
                if m.get("id") is not None:
                    send({"jsonrpc": "2.0", "id": m["id"], "error": {"code": -32603, "message": str(e)}})


if __name__ == "__main__":
    main()
