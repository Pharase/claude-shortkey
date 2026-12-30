#!/usr/bin/env python3
"""Per-language benchmark: token savings and speed.

    python3 benchmarks/run.py                  # writes benchmarks/results.json + RESULTS.md
    python3 benchmarks/run.py --update-readme  # also refreshes the table in README.md
    python3 benchmarks/run.py --no-run         # token and latency numbers only (fast)
    python3 benchmarks/run.py --from-json --update-readme   # re-render from the last results

Token counts are estimates: 1 token ≈ 4 characters of code or JSON.

Without shortkey, Claude writes the whole program (output tokens).
With shortkey, Claude writes a find call and a run call that changes 2 values (output tokens),
and reads the find reply and the run header (input tokens). Program output is the same
either way, so it is left out.

Cost uses the 5:1 output:input price ratio of current Claude models
(Haiku, Sonnet and Opus): cost ∝ 5 × output + input.
"""
import json
import os
import subprocess
import platform
import re
import shutil
import statistics
import sys
import tempfile
import threading
import time
from http.server import HTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
os.environ.setdefault("SHORTKEY_HOME", tempfile.mkdtemp())   # clean stats, no user templates
sys.path.insert(0, str(ROOT / "server"))
sys.path.insert(0, str(ROOT / "tests"))
import shortkey  # noqa: E402
from test_languages import JsonHandler, make_fixtures, runtime_ok, MANUAL  # noqa: E402

OUT_PRICE = 5.0
LANG_NAMES = {"python": "Python", "javascript": "JavaScript", "typescript": "TypeScript", "bash": "Bash",
              "go": "Go", "ruby": "Ruby", "php": "PHP", "rust": "Rust", "java": "Java", "csharp": "C#",
              "c": "C", "cpp": "C++", "powershell": "PowerShell", "r": "R", "lua": "Lua",
              "kotlin": "Kotlin", "dart": "Dart", "flutter": "Flutter", "abl": "OpenEdge ABL",
              "appsscript": "Google Apps Script"}


def tok(s):
    return max(1, round(len(s) / 4))


def typical_change(tpl):
    """The 2 vars a user most often changes (the first two), with a new value of the same type."""
    out = {}
    for name, spec in list(tpl["vars"].items())[:2]:
        d = spec.get("default")
        if spec.get("type") in ("int", "float"):
            out[name] = (d or 0) + 1
        else:
            out[name] = f"my_{d}" if isinstance(d, str) and d else "value"
    return out


def tokens_for(tpl):
    code, _ = shortkey.render(tpl, {})
    query = " ".join(tpl["family"].split("-"))
    find_call = json.dumps({"task": query, "lang": tpl["lang"]})
    run_call = json.dumps({"id": tpl["id"], "vars": typical_change(tpl)})
    find_reply = shortkey.t_find({"task": query, "lang": tpl["lang"]})
    run_header = (f"wrote shortkey_out/{tpl['id']}.x ({len(code)} chars; ~{len(code) // 4} tokens not written "
                  "by Claude)\nexit 0 in 0.1s")
    out_tok = tok(find_call) + tok(run_call) + 30          # +30: tool-call wrapper for the two calls
    in_tok = tok(find_reply) + tok(run_header)
    return {"code": tok(code), "out": out_tok, "in": in_tok, "found_first": find_reply.startswith(tpl["id"])}


def timed(fn, n=5):
    ts = []
    for _ in range(n):
        t0 = time.perf_counter()
        fn()
        ts.append((time.perf_counter() - t0) * 1000)
    return statistics.median(ts)


def run_once(tpl, work, url):
    vars_ = {"url": url} if "url" in tpl["vars"] else {}
    t0 = time.perf_counter()
    out = shortkey.t_run({"id": tpl["id"], "vars": vars_, "cwd": str(work), "timeout": 300})
    return time.perf_counter() - t0, "exit 0" in out


def measure_language(lang, tpls, url, do_run):
    family = [t for t in tpls.values() if t["lang"] == lang and not t.get("universal")]
    uni = shortkey.universal_for(lang, tpls)
    toks = [tokens_for(t) for t in family]
    code = sum(x["code"] for x in toks)
    out = sum(x["out"] for x in toks)
    inn = sum(x["in"] for x in toks)
    r = {
        "templates": len(family),
        "avg_code_tokens": round(code / len(toks)),
        "avg_out_tokens": round(out / len(toks)),
        "avg_in_tokens": round(inn / len(toks)),
        "output_saving_pct": round(100 * (1 - out / code), 1),
        "cost_saving_pct": round(100 * (1 - (OUT_PRICE * out + inn) / (OUT_PRICE * code)), 1),
        "search_top1_pct": round(100 * sum(x["found_first"] for x in toks) / len(toks)),
    }
    if uni:
        skel, _ = shortkey.render(uni, {})
        r["universal_boilerplate_tokens"] = tok(skel) - tok(uni["vars"]["body"]["default"])
    samples = family[:5]
    r["search_ms"] = round(statistics.median(
        timed(lambda t=t: shortkey.t_find({"task": " ".join(t["family"].split("-")), "lang": lang}), 3)
        for t in samples), 2)
    rendered = [(t, shortkey.render(t, {})[0]) for t in samples]
    r["render_ms"] = round(statistics.median(timed(lambda t=t: shortkey.render(t, {}), 20) for t in samples), 3)
    r["trace_ms"] = round(statistics.median(timed(lambda c=c: shortkey.trace_code(c, lang, tpls), 3)
                                            for _, c in rendered), 2)
    runnable = [t for t in family if t.get("autorun", lang not in shortkey.NO_AUTORUN_LANGS)]
    if do_run and lang not in MANUAL and runnable and runtime_ok(runnable[0]):
        cold, warm, ok = [], [], 0
        for t in runnable:
            work = Path(tempfile.mkdtemp())
            make_fixtures(work)
            if lang == "csharp" and os.environ.get("SHORTKEY_NUGET_OFFLINE"):
                (work / "nuget.config").write_text('<?xml version="1.0"?><configuration><packageSources>'
                                                   '<clear /></packageSources></configuration>')
            c, ok1 = run_once(t, work, url)
            w, ok2 = run_once(t, work, url)
            cold.append(c)
            warm.append(w)
            ok += ok1 and ok2
            shutil.rmtree(work, ignore_errors=True)
        r.update(run_ok=f"{ok}/{len(runnable)}", cold_run_s=round(statistics.median(cold), 2),
                 warm_run_s=round(statistics.median(warm), 2))
    else:
        r.update(run_ok="not run", cold_run_s=None, warm_run_s=None)
    return r


def markdown(data):
    o, m = data["overall"], data["meta"]
    lines = [
        f"**All {o['templates']} templates: Claude writes {o['output_saving_pct']}% fewer output tokens; "
        f"total token cost is {o['cost_saving_pct']}% lower** (5:1 output:input price). "
        f"Fixed cost: the tool definitions add ~{o['tool_definitions_tokens']} input tokens per session.",
        "",
        "| Language | Templates | Hand-written code (tokens) | With shortkey: written / read | Output tokens saved | "
        "Cost saved | Search top-1 | Search | Trace | Run cold / warm | Runs OK | Universal skeleton saves |",
        "|---|---|---|---|---|---|---|---|---|---|---|---|",
    ]
    for lang, r in data["languages"].items():
        run = f"{r['cold_run_s']} s / {r['warm_run_s']} s" if r["cold_run_s"] is not None else "–"
        lines.append(
            f"| {LANG_NAMES[lang]} | {r['templates']} | {r['avg_code_tokens']} | {r['avg_out_tokens']} / "
            f"{r['avg_in_tokens']} | **{r['output_saving_pct']}%** | {r['cost_saving_pct']}% | {r['search_top1_pct']}% | "
            f"{r['search_ms']} ms | {r['trace_ms']} ms | {run} | {r['run_ok']} | "
            f"~{r.get('universal_boilerplate_tokens', '–')} tokens |")
    lines += ["",
              f"Measured {m['date']} on {m['machine']}, Python {m['python']}. Token counts ≈ characters ÷ 4. "
              "Hand-written = the template's full code. With shortkey = a find call plus a run call that changes "
              "2 values (written), and the find reply plus the run header (read). Program output is the same "
              "either way. Cold runs include compiling; warm runs of Rust, C, C++ and Java use the binary cache, and "
              "C# and Kotlin cache their own builds. Go's cold run includes compiling its standard library on a new machine. JavaScript and TypeScript use bun when installed. Languages marked "
              "\"not run\" have no run times here; ABL needs a licensed OpenEdge, and the plugin "
              "never starts Flutter and Apps Script templates."]
    return "\n".join(lines)


def comparison(data):
    """Before/after table against benchmarks/baseline-0.2.0.json."""
    bf = ROOT / "benchmarks" / "baseline-0.2.0.json"
    if not bf.exists() or not data.get("overhead"):
        return ""
    base = json.loads(bf.read_text(encoding="utf-8"))
    b, a = base["overhead"], data["overhead"]

    def row(label, before, after, unit, fmt="{:.2f}"):
        speed = f"{before / after:.0f}× faster" if after and before / after >= 1.5 else "≈ same"
        return f"| {label} | {fmt.format(before)} {unit} | {fmt.format(after)} {unit} | {speed} |"

    lines = [f"**v{base['version']} → v{data['meta'].get('version', 'now')}** (`benchmarks/overhead.py`, medians). "
             f"Before: measured {base['overhead_measured']}. After: measured {data['meta']['date']} on {data['meta']['machine']}.", "",
             "| Measure | Before | After | Change |", "|---|---|---|---|",
             row("Search (`shortkey_find`)", b["find_ms"], a["find_ms"], "ms", "{:.2f}"),
             row("Fill and write a template", b["render_ms"], a["render_ms"], "ms"),
             row("Trace code to its template", b["trace_ms"], a["trace_ms"], "ms", "{:.3f}"),
             row("Hook work per file (in-process)", b.get("hook_work_ms", 0), a.get("hook_work_ms", 0), "ms"),
             row("Hook end to end (incl. Python start-up)", b["hook_learn_ms"], a["hook_learn_ms"], "ms", "{:.0f}")]
    for lang, name in (("rs", "Rust"), ("c", "C"), ("cpp", "C++"), ("java", "Java")):
        if lang in b["compile_warm_s"] and lang in a["compile_warm_s"]:
            lines.append(row(f"{name} warm run (binary cache)", b["compile_warm_s"][lang] * 1000,
                             a["compile_warm_s"][lang] * 1000, "ms", "{:.0f}"))
    for tid, name in (("js-grep-lines", "JavaScript warm run"), ("ts-word-freq", "TypeScript warm run")):
        if tid in b.get("js_ts_run_s", {}) and tid in a.get("js_ts_run_s", {}):
            lines.append(row(f"{name} (bun when installed)", b["js_ts_run_s"][tid] * 1000,
                             a["js_ts_run_s"][tid] * 1000, "ms", "{:.0f}"))
    bo, ao = base["results"]["overall"], data["overall"]
    lines += ["", f"Token savings: {bo['output_saving_pct']}% → {ao['output_saving_pct']}% fewer output tokens, "
                  f"{bo['cost_saving_pct']}% → {ao['cost_saving_pct']}% lower token cost "
                  f"(tool definitions: ~{bo['tool_definitions_tokens']} → ~{ao['tool_definitions_tokens']} input tokens)."]
    return "\n".join(lines)


def write_reports(data):
    table = markdown(data)
    comp = comparison(data)
    if comp:
        table = comp + "\n\n" + table
    (ROOT / "benchmarks" / "RESULTS.md").write_text(
        "# Benchmark results\n\nGenerated by `python3 benchmarks/run.py`. See the script header for the method.\n\n"
        + table + "\n", encoding="utf-8")
    if "--update-readme" in sys.argv:
        readme = ROOT / "README.md"
        readme.write_text(re.sub(r"<!-- BENCH:START -->.*<!-- BENCH:END -->",
                                 lambda _: "<!-- BENCH:START -->\n" + table + "\n<!-- BENCH:END -->",
                                 readme.read_text(encoding="utf-8"), flags=re.S), encoding="utf-8")
    return table


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    if "--from-json" in sys.argv:
        print(write_reports(json.loads((ROOT / "benchmarks" / "results.json").read_text(encoding="utf-8"))))
        return
    do_run = "--no-run" not in sys.argv
    httpd = HTTPServer(("127.0.0.1", 0), JsonHandler)
    threading.Thread(target=httpd.serve_forever, daemon=True).start()
    url = f"http://127.0.0.1:{httpd.server_port}/json"
    tpls = shortkey.load_templates()
    shortkey.get_index()  # build once
    langs = sorted({t["lang"] for t in tpls.values()}, key=lambda l: list(LANG_NAMES).index(l))
    results = {}
    for lang in langs:
        results[lang] = measure_language(lang, tpls, url, do_run)
        print(f"{lang:11} {results[lang]}", flush=True)
    rows = results.values()
    all_code = sum(r["avg_code_tokens"] * r["templates"] for r in rows)
    all_out = sum(r["avg_out_tokens"] * r["templates"] for r in rows)
    all_in = sum(r["avg_in_tokens"] * r["templates"] for r in rows)
    overall = {"templates": sum(r["templates"] for r in rows),
               "output_saving_pct": round(100 * (1 - all_out / all_code), 1),
               "cost_saving_pct": round(100 * (1 - (OUT_PRICE * all_out + all_in) / (OUT_PRICE * all_code)), 1),
               "tool_definitions_tokens": tok(json.dumps([{k: v for k, v in t.items() if k != "fn"}
                                                          for t in shortkey.TOOLS]))}
    meta = {"date": time.strftime("%Y-%m-%d"), "python": platform.python_version(), "version": shortkey.VERSION,
            "machine": f"{platform.system()} {platform.machine()}, {os.cpu_count()} CPUs"}
    ov = subprocess.run([sys.executable, str(ROOT / "benchmarks" / "overhead.py")], capture_output=True, text=True)
    overhead = json.loads(ov.stdout) if ov.returncode == 0 else {}
    data = {"meta": meta, "overall": overall, "languages": results, "overhead": overhead}
    (ROOT / "benchmarks" / "results.json").write_text(json.dumps(data, indent=2))
    print(write_reports(data))
    httpd.shutdown()


if __name__ == "__main__":
    main()
