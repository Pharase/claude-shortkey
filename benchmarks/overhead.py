#!/usr/bin/env python3
"""Tool-call overhead and hook latency for one checkout of Shortkey Code.

    python3 benchmarks/overhead.py [--root DIR] [--out FILE.json]

Measures, in milliseconds (median of repeated calls in one warm server process,
like a long-running MCP server):
  find_ms        shortkey_find
  render_ms      shortkey_run with run=false (render + write the file)
  trace_ms       shortkey_trace on a rendered template
  hook_learn_ms  PostToolUse hook end to end (new process), code that is NOT a template
  hook_match_ms  same, for code that matches a template
  hook_work_ms   the hook's own work per file (fingerprint, lookup, learning), without process start-up
  compile_warm_s second run of a compiled template (rust, c, cpp, java), seconds
  js_ts_run_s    warm run of a JavaScript and a TypeScript template with the default runtime, seconds
"""
import json
import os
import shutil
import statistics
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(sys.argv[sys.argv.index("--root") + 1]) if "--root" in sys.argv else Path(__file__).resolve().parent.parent
os.environ["SHORTKEY_HOME"] = tempfile.mkdtemp()
sys.path.insert(0, str(ROOT / "server"))
import shortkey  # noqa: E402

SCRIPT = """# summarize sizes of files in a folder
import os
import sys

ROOT = "{root}"
LIMIT = {limit}

total = 0
count = 0
for dirpath, dirnames, filenames in os.walk(ROOT):
    for name in filenames:
        path = os.path.join(dirpath, name)
        try:
            total += os.path.getsize(path)
            count += 1
        except OSError:
            pass
print(count, "files", total, "bytes")
"""


def med(fn, n):
    ts = []
    for _ in range(n):
        t0 = time.perf_counter()
        fn()
        ts.append((time.perf_counter() - t0) * 1000)
    return round(statistics.median(ts), 3)


def hook_ms(code, name, n=7):
    work = Path(tempfile.mkdtemp())
    f = work / name
    f.write_text(code)
    payload = json.dumps({"tool_name": "Write", "tool_input": {"file_path": str(f)}, "cwd": str(work)})
    launcher = ROOT / "server" / "learn-hook"            # what Claude Code runs since 0.6.0; a shell script
    cmd = [str(launcher)] if launcher.exists() and os.name != "nt" else [sys.executable, str(ROOT / "server" / "learn.py"), "hook"]
    ts = []
    for _ in range(n):
        t0 = time.perf_counter()
        subprocess.run(cmd, input=payload,
                       capture_output=True, text=True, env=dict(os.environ))
        ts.append((time.perf_counter() - t0) * 1000)
    shutil.rmtree(work)
    return round(statistics.median(ts), 1)


def main():
    work = Path(tempfile.mkdtemp())
    (work / "data.csv").write_text("a,b\n1,2\n")
    res = {}
    res["find_ms"] = med(lambda: shortkey.t_find({"task": "summarize csv file", "lang": "python"}), 30)
    res["render_ms"] = med(lambda: shortkey.t_run({"id": "py-csv-summary", "run": False, "cwd": str(work)}), 30)
    code = shortkey.render(shortkey.load_templates()["rs-word-freq"], {"top": 5})[0]
    res["trace_ms"] = med(lambda: shortkey.trace_code(code, "rust"), 30)
    res["hook_learn_ms"] = hook_ms(SCRIPT.format(root=".", limit=10), "sizes.py")
    match = shortkey.render(shortkey.load_templates()["py-word-freq"], {"path": "notes.txt"})[0]
    res["hook_match_ms"] = hook_ms(match, "wf.py")
    import learn
    hw = Path(tempfile.mkdtemp())
    for name, code in (("sizes.py", SCRIPT.format(root=".", limit=10)), ("wf.py", match)):
        (hw / name).write_text(code)
    payloads = [{"tool_name": "Write", "tool_input": {"file_path": str(hw / n)}, "cwd": str(hw)}
                for n in ("sizes.py", "wf.py")]
    learn.handle_hook(payloads[1])                                         # build caches once
    res["hook_work_ms"] = med(lambda: [learn.handle_hook(pl) for pl in payloads], 15) / 2
    shutil.rmtree(hw)
    warm = {}
    for tid in ("rs-word-freq", "c-word-freq", "cpp-word-freq", "java-word-freq"):
        (work / "input.txt").write_text("alpha beta beta\n")
        tpl = shortkey.load_templates()[tid]
        steps, missing = shortkey.resolve_steps(tpl, work / "x")
        if missing:
            continue
        shortkey.t_run({"id": tid, "cwd": str(work)})                      # cold
        t0 = time.perf_counter()
        shortkey.t_run({"id": tid, "cwd": str(work)})                      # warm
        warm[tid.split("-")[0]] = round(time.perf_counter() - t0, 3)
    res["compile_warm_s"] = warm
    js = {}
    (work / "input.txt").write_text("alpha beta beta gamma\n")
    for tid in ("js-grep-lines", "ts-word-freq"):
        shortkey.t_run({"id": tid, "cwd": str(work)})                      # warm up (tsx/npx caches)
        ts = []
        for _ in range(3):
            t0 = time.perf_counter()
            shortkey.t_run({"id": tid, "cwd": str(work)})
            ts.append(time.perf_counter() - t0)
        js[tid] = round(statistics.median(ts), 3)
    res["js_ts_run_s"] = js
    shutil.rmtree(work)
    out = json.dumps(res, indent=2)
    if "--out" in sys.argv:
        Path(sys.argv[sys.argv.index("--out") + 1]).write_text(out)
    print(out)


if __name__ == "__main__":
    main()
