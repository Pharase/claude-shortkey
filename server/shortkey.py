#!/usr/bin/env python3
"""
claude-shortkey: an MCP server that saves Claude output tokens.

Instead of Claude writing a whole script, it sends a tiny request
(task + language), gets back a template id and its variable names,
then sends only the variable values. The server fills the template,
writes the file, runs it, and returns a short, truncated result.

Pure Python standard library. No pip install needed.
Protocol: MCP over stdio (newline-delimited JSON-RPC 2.0).
"""
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

VERSION = "0.2.0"
ROOT = Path(__file__).resolve().parent.parent
BUILTIN_DIR = ROOT / "templates"
HOME = Path(os.environ.get("SHORTKEY_HOME", str(Path.home() / ".claude-shortkey")))
USER_TPL_DIR = HOME / "templates"
STATS_FILE = HOME / "stats.json"
MAX_OUT = int(os.environ.get("SHORTKEY_MAX_OUTPUT", "2000"))
RUN_TIMEOUT = int(os.environ.get("SHORTKEY_TIMEOUT", "60"))

# Template generation (optional): a cheap/local model writes new templates.
GEN_PROVIDER = os.environ.get("SHORTKEY_PROVIDER", "anthropic")  # anthropic | openai
GEN_MODEL = os.environ.get("SHORTKEY_MODEL", "claude-haiku-5-5")
GEN_URL = os.environ.get("SHORTKEY_API_URL", "")

sys.path.insert(0, str(Path(__file__).resolve().parent))
import indexer  # noqa: E402
import learn  # noqa: E402

LANG_ALIASES = indexer.LANG_ALIASES
# Each runner is a list of steps; each step is a command. "{file}" = source file,
# "{bin}" = compiled binary next to it. "a|b" in the program slot = first one installed.
RUNNERS = {
    "python": [["python3|python|py", "{file}"]],
    "javascript": [["node", "{file}"]],
    "typescript": [["tsx|npx", "{file}"]],
    "bash": [["bash", "{file}"]],
    "go": [["go", "run", "{file}"]],
    "ruby": [["ruby", "{file}"]],
    "php": [["php", "{file}"]],
    "rust": [["rustc", "-O", "--edition", "2021", "{file}", "-o", "{bin}"], ["{bin}"]],
    "java": [["java", "{file}"]],
    "csharp": [["dotnet", "run", "{file}", "--"]],
    "c": [["gcc|cc|clang", "-O2", "-std=c11", "{file}", "-o", "{bin}", "-lm"], ["{bin}"]],
    "cpp": [["g++|c++|clang++", "-O2", "-std=c++17", "{file}", "-o", "{bin}"], ["{bin}"]],
    "powershell": [["pwsh|powershell", "-NoProfile", "-NonInteractive", "-File", "{file}"]],
    "r": [["Rscript", "{file}"]],
    "lua": [["lua|lua5.4|lua5.3|luajit", "{file}"]],
    "kotlin": [["kotlin", "{file}"]],
    "abl": [["_progres", "-b", "-p", "{file}"]],
    "dart": [["dart", "run", "{file}"]],
    "flutter": [["flutter", "run", "-t", "{file}"]],
}
EXT = {"python": "py", "javascript": "mjs", "typescript": "mts", "bash": "sh", "go": "go",
       "ruby": "rb", "php": "php", "rust": "rs", "java": "java", "csharp": "cs", "c": "c",
       "cpp": "cpp", "powershell": "ps1", "r": "R", "lua": "lua", "kotlin": "main.kts",
       "abl": "p", "dart": "dart", "flutter": "dart"}
NO_AUTORUN_LANGS = {"flutter"}  # apps that need a device/emulator

PH = re.compile(r"\{\{\s*([A-Za-z_][A-Za-z0-9_]*)\s*(?:\|\s*([a-z]+)\s*)?\}\}")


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
    meta["body"] = body
    meta["source"] = source
    return meta


def template_dirs():
    dirs = [BUILTIN_DIR]
    extra = os.environ.get("SHORTKEY_TEMPLATES", "")
    dirs += [Path(p) for p in extra.split(os.pathsep) if p]
    dirs.append(USER_TPL_DIR)  # last wins: user templates override built-ins
    return dirs


def load_templates():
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
    return out


_INDEX = {"sig": None, "index": None}


def _signature():
    files = []
    for d in template_dirs():
        if d.is_dir():
            files += [(str(f), f.stat().st_mtime_ns) for f in d.glob("*.tpl")]
    try:
        runs = STATS_FILE.stat().st_mtime_ns
    except OSError:
        runs = 0
    return tuple(sorted(files)), runs


def get_index():
    """The search index, rebuilt whenever a template file or the usage stats change."""
    sig = _signature()
    if sig != _INDEX["sig"]:
        _INDEX["index"] = indexer.TemplateIndex(load_templates(), load_stats().get("by_template", {}),
                                                min_score=float(os.environ.get("SHORTKEY_MIN_SCORE", "2.5")))
        _INDEX["sig"] = sig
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
    j = json.dumps(s)
    if lang in ("kotlin", "dart", "flutter"):      # "$x" interpolates
        return j.replace("$", "\\$")
    if lang == "ruby":                             # "#{x}", "#@x", "#$x" interpolate
        return j.replace("#", "\\#")
    return j                                       # Python, JS/TS, Go, Java, C#, C, C++, R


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


def resolve_steps(tpl, path):
    """Return (steps, missing_program). Each step is a concrete argv list."""
    raw = tpl.get("run") or RUNNERS.get(tpl["lang"])
    if not raw:
        return None, None
    if isinstance(raw[0], str):
        raw = [raw]
    ext = "." + EXT.get(tpl["lang"], "")
    stem = path.name[: -len(ext)] if path.name.endswith(ext) else path.stem
    binp = str(path.with_name(stem + (".exe" if os.name == "nt" else "")))
    steps = []
    for step in raw:
        prog, rest = step[0], list(step[1:])
        if prog != "{bin}":
            choices = prog.split("|")
            prog = next((c for c in choices if shutil.which(c)), None)
            if prog is None:
                return None, choices[0]
            if prog == "npx" and tpl["lang"] == "typescript":
                rest = ["--yes", "tsx"] + rest
        final = tpl.get("_final", {})
        rest = [PH.sub(lambda m: apply_filter(final.get(m.group(1), ""), m.group(2), "bash"), a) for a in rest]
        steps.append([a.replace("{file}", str(path)).replace("{bin}", binp).replace("{dir}", str(path.parent))
                      for a in [prog] + rest])
    return steps, None


def clip(s, limit=MAX_OUT):
    if len(s) <= limit:
        return s
    head = int(limit * 0.6)
    tail = limit - head
    return s[:head] + f"\n...[{len(s) - limit} chars cut]...\n" + s[-tail:]


# ---------------------------------------------------------------- stats

def load_stats():
    try:
        return json.loads(STATS_FILE.read_text())
    except Exception:
        return {"runs": 0, "chars_saved": 0, "by_template": {}}


def add_stats(tpl_id, chars_saved):
    st = load_stats()
    st["runs"] += 1
    st["chars_saved"] += max(0, chars_saved)
    st["by_template"][tpl_id] = st["by_template"].get(tpl_id, 0) + 1
    try:
        HOME.mkdir(parents=True, exist_ok=True)
        STATS_FILE.write_text(json.dumps(st))
    except OSError as e:
        log("stats not saved:", e)


# ---------------------------------------------------------------- tools

def t_find(args):
    task = args.get("task", "")
    lang = norm_lang(args.get("lang", ""))
    hits = get_index().search(task, lang, top_k=int(args.get("limit", 3)))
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


def t_run(args):
    tpls = load_templates()
    tid = args.get("id") or args.get("template_id")
    if tid not in tpls:
        raise ValueError(f"unknown template '{tid}'. Use shortkey_find.")
    tpl = tpls[tid]
    values = args.get("vars") or {}
    code, unknown = render(tpl, values)

    cwd = Path(args.get("cwd") or os.getcwd()).expanduser()
    out = args.get("out") or f"shortkey_out/{tid}.{EXT.get(tpl['lang'], 'txt')}"
    path = Path(out).expanduser()
    if not path.is_absolute():
        path = cwd / path
    if path.exists() and not args.get("overwrite", True):
        raise ValueError(f"{path} exists (set overwrite=true)")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(code, encoding="utf-8")
    if tpl["lang"] == "bash":
        path.chmod(0o755)

    request_chars = len(json.dumps(values)) + len(tid)
    add_stats(tid, len(code) - request_chars)
    msg = [f"wrote {path} ({len(code)} chars; ~{max(0, len(code) - request_chars) // 4} tokens not written by Claude)"]
    if unknown:
        msg.append(f"warning: ignored unknown vars {unknown}")
    if args.get("show_code"):
        msg.append("--- code ---\n" + code)

    should_run = args.get("run")
    if should_run is None:
        should_run = tpl.get("autorun", tpl["lang"] not in NO_AUTORUN_LANGS)
    steps, missing = resolve_steps(tpl, path)
    if missing:
        msg.append(f"not run: '{missing}' is not installed")
        return "\n".join(msg)
    if not steps:
        msg.append(f"no runner known for {tpl['lang']}")
        return "\n".join(msg)
    extra = [str(a) for a in tpl.get("run_args", [])] + [str(a) for a in args.get("args", [])]
    steps[-1] = steps[-1] + extra
    if not should_run:
        msg.append("not run. start with: " + " && ".join(" ".join(shlex.quote(a) for a in st) for st in steps))
        return "\n".join(msg)

    timeout = int(args.get("timeout", RUN_TIMEOUT))
    t0 = time.time()
    for i, cmd in enumerate(steps):
        last = i == len(steps) - 1
        try:
            p = subprocess.run(cmd, cwd=str(cwd), capture_output=True, text=True,
                               timeout=timeout, stdin=subprocess.DEVNULL)
        except subprocess.TimeoutExpired as e:
            out_s = e.stdout.decode(errors="replace") if isinstance(e.stdout, bytes) else (e.stdout or "")
            msg.append(f"timeout after {timeout}s" + ("" if last else " (build step)"))
            if out_s:
                msg.append("--- stdout ---\n" + clip(out_s))
            return "\n".join(msg)
        if not last and p.returncode != 0:
            msg.append(f"build failed (exit {p.returncode})")
            msg.append("--- build output ---\n" + clip((p.stdout + p.stderr).rstrip()))
            return "\n".join(msg)
    msg.append(f"exit {p.returncode} in {time.time() - t0:.1f}s")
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
    dest.write_text(text if text.endswith("\n") else text + "\n", encoding="utf-8")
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


GEN_PROMPT = """Write a reusable code template.
Task: {task}
Language: {lang}

Output ONLY this format, no markdown fences, no commentary:
1) A JSON object on the first lines with keys:
   "id" (lowercase, dashes, start with "gen-"), "lang", "desc" (one line),
   "tags" (5-8 descriptive search words: verbs like fetch/parse/convert, nouns like csv/folder/user,
   formats like json/xml), "vars" (object: name -> {{"default": value, "desc": "..."}}).
2) A line containing only ---
3) The complete runnable program. Put every value a user may want to change
   (paths, urls, names, numbers) behind a placeholder {{{{name}}}}.
   For a string literal use {{{{name|q}}}} (inserts a quoted string). For numbers use {{{{name}}}}
   and set "type": "int" in that var. For shell args use {{{{name|sh}}}}.
Standard library only. Print a short, useful result. Defaults must make it run."""


def call_model(prompt):
    if GEN_PROVIDER == "openai":  # any OpenAI-compatible endpoint, e.g. Ollama, LM Studio, OpenRouter
        url = GEN_URL or "http://localhost:11434/v1/chat/completions"
        headers = {"content-type": "application/json"}
        if os.environ.get("SHORTKEY_API_KEY"):
            headers["authorization"] = "Bearer " + os.environ["SHORTKEY_API_KEY"]
        body = {"model": GEN_MODEL, "messages": [{"role": "user", "content": prompt}], "max_tokens": 2000}
    else:
        key = os.environ.get("ANTHROPIC_API_KEY") or os.environ.get("SHORTKEY_API_KEY")
        if not key:
            raise RuntimeError("template generation is not set up: set ANTHROPIC_API_KEY, or "
                               "SHORTKEY_PROVIDER=openai for a local model (see README). "
                               "Or write the code yourself and call shortkey_save.")
        url = GEN_URL or "https://api.anthropic.com/v1/messages"
        headers = {"content-type": "application/json", "x-api-key": key, "anthropic-version": "2023-06-01"}
        body = {"model": GEN_MODEL, "max_tokens": 2000, "messages": [{"role": "user", "content": prompt}]}
    req = urllib.request.Request(url, data=json.dumps(body).encode(), headers=headers, method="POST")
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            resp = json.load(r)
    except urllib.error.HTTPError as e:
        raise RuntimeError(f"model API error {e.code}: {e.read().decode(errors='replace')[:300]}")
    if GEN_PROVIDER == "openai":
        return resp["choices"][0]["message"]["content"]
    return "".join(b.get("text", "") for b in resp.get("content", []) if b.get("type") == "text")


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
    raw = clean_generated(call_model(GEN_PROMPT.format(task=task, lang=lang)))
    tpl = parse_template(raw)
    if args.get("save", True):
        tpl, dest = save_template_text(raw, overwrite=True)
        return f"generated + saved {tpl['id']} [{tpl['lang']}] {tpl['desc']} | vars: {var_sig(tpl)}" + tag_hint(tpl)
    return f"generated {tpl['id']} (not saved) | vars: {var_sig(tpl)}"


def t_stats(args):
    st = load_stats()
    top = sorted(st["by_template"].items(), key=lambda x: -x[1])[:5]
    return (f"runs: {st['runs']} | code chars Claude did not write: {st['chars_saved']} "
            f"(~{st['chars_saved'] // 4} output tokens)\n"
            f"templates available: {len(load_templates())}\n"
            "top: " + (", ".join(f"{k}×{v}" for k, v in top) or "-"))


TOOLS = [
    {"name": "shortkey_find",
     "description": "Find a ready code template for a small task. Send a few words + language; get ids and var names. Use before writing common scripts.",
     "inputSchema": {"type": "object", "properties": {
         "task": {"type": "string", "description": "2-6 words, e.g. 'csv summary'"},
         "lang": {"type": "string", "description": "python, js, ts, bash, go, rust, java, c#, c, cpp, ruby, php, powershell, r, lua, kotlin, dart, flutter, abl"},
         "limit": {"type": "integer", "default": 3}}, "required": ["task"]},
     "fn": t_find},
    {"name": "shortkey_run",
     "description": "Fill a template with vars, write the file, run it, return short output. Send only vars you change.",
     "inputSchema": {"type": "object", "properties": {
         "id": {"type": "string"},
         "vars": {"type": "object", "description": "var name -> value"},
         "out": {"type": "string", "description": "file path (default shortkey_out/<id>.<ext>)"},
         "cwd": {"type": "string", "description": "working dir (default server cwd)"},
         "run": {"type": "boolean", "description": "default: true unless template is a server"},
         "args": {"type": "array", "items": {"type": "string"}},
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
     "description": "Have a cheap/local model write and save a new template when shortkey_find has no match.",
     "inputSchema": {"type": "object", "properties": {
         "task": {"type": "string"}, "lang": {"type": "string"},
         "save": {"type": "boolean", "default": True}}, "required": ["task", "lang"]},
     "fn": t_generate},
    {"name": "shortkey_stats",
     "description": "Show how many output tokens shortkey has saved.",
     "inputSchema": {"type": "object", "properties": {}},
     "fn": t_stats},
]
def t_learn(args):
    action = args.get("action", "list")
    if action == "list":
        return learn.list_learned(int(args.get("limit", 10)))
    if action == "forget":
        return learn.forget(args.get("id", ""))
    if action == "promote":
        return learn.promote(args.get("id", ""))
    raise ValueError("action must be list, forget or promote")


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


def handle(msg):
    mid = msg.get("id")
    method = msg.get("method")
    params = msg.get("params") or {}
    if mid is None:  # notification: no reply
        return
    if method == "initialize":
        result = {"protocolVersion": params.get("protocolVersion", "2025-06-18"),
                  "capabilities": {"tools": {"listChanged": False}},
                  "serverInfo": {"name": "claude-shortkey", "version": VERSION}}
    elif method == "ping":
        result = {}
    elif method == "tools/list":
        result = {"tools": [{k: v for k, v in t.items() if k != "fn"} for t in TOOLS]}
    elif method == "tools/call":
        tool = TOOL_MAP.get(params.get("name"))
        if not tool:
            send({"jsonrpc": "2.0", "id": mid, "error": {"code": -32602, "message": f"unknown tool {params.get('name')}"}})
            return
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


def main():
    log(f"v{VERSION} ready; {len(load_templates())} templates")
    for line in sys.stdin:
        line = line.strip()
        if not line:
            continue
        try:
            msg = json.loads(line)
        except json.JSONDecodeError:
            send({"jsonrpc": "2.0", "id": None, "error": {"code": -32700, "message": "parse error"}})
            continue
        for m in (msg if isinstance(msg, list) else [msg]):
            try:
                handle(m)
            except Exception as e:
                log("internal error:", e)
                if m.get("id") is not None:
                    send({"jsonrpc": "2.0", "id": m["id"], "error": {"code": -32603, "message": str(e)}})


if __name__ == "__main__":
    main()
