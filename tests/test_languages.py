"""Run every template in every language whose toolchain is installed.

- Scripts run with default vars (URLs point at a local test server) and must exit 0.
- Server templates are started, must answer GET /health, then are stopped.
- Templates whose toolchain is missing are reported as skipped.

Run:  python3 -m unittest tests.test_languages -v
Only some languages:  SHORTKEY_LANGS=rust,java python3 -m unittest tests.test_languages
"""
import json
import os
import shutil
import socket
import subprocess
import sys
import tempfile
import threading
import time
import unittest
import urllib.request
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "server"))
import shortkey  # noqa: E402

ONLY = {shortkey.norm_lang(x) for x in os.environ.get("SHORTKEY_LANGS", "").split(",") if x}
# Languages that need a licensed or very large runtime, or Google's servers: checked elsewhere, not run here.
# (Apps Script templates run against in-memory fakes in tests/test_apps_script.py.)
MANUAL = {"abl", "flutter", "appsscript"}


class JsonHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        body = json.dumps({"ok": True, "items": [1, 2, 3]}).encode()
        self.send_response(200)
        self.send_header("content-type", "application/json")
        self.send_header("content-length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *a):
        pass


def free_port():
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


def make_fixtures(d: Path):
    (d / "data.csv").write_text("name,age,city,score\nann,31,Paris,88\nbob,25,Rome,72\ncy,40,Paris,95\n")
    (d / "config.ini").write_text("; demo\nname = demo\n[server]\nhost = localhost\nport = 8080\n")
    (d / "data.json").write_text(json.dumps({"items": [{"id": 1, "name": "a"}, {"id": 2, "name": "b"}]}))
    (d / "input.txt").write_text("contact ann@x.com or bob@y.org\nERROR disk full\nann@x.com again\nok fine words words\n")
    (d / "my file.txt").write_text("x")
    (d / "sub").mkdir(exist_ok=True)
    (d / "sub" / "big.log").write_text("y" * 5000)


def runtime_ok(tpl):
    """True if every program the template needs is installed (same rules as the server)."""
    try:
        shortkey.plan(tpl, Path(tempfile.gettempdir()) / f"probe.{shortkey.EXT[tpl['lang']]}", "")
        return True
    except LookupError:
        return False


class LanguageTemplates(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.httpd = HTTPServer(("127.0.0.1", 0), JsonHandler)
        threading.Thread(target=cls.httpd.serve_forever, daemon=True).start()
        cls.url = f"http://127.0.0.1:{cls.httpd.server_port}/json"
        cls.tmp = Path(tempfile.mkdtemp())
        os.environ["SHORTKEY_HOME"] = str(cls.tmp / "home")

    @classmethod
    def tearDownClass(cls):
        cls.httpd.shutdown()
        shutil.rmtree(cls.tmp, ignore_errors=True)

    def test_templates(self):
        results = {"pass": [], "fail": [], "skip": []}
        for tid, tpl in sorted(shortkey.load_templates().items()):
            if ONLY and tpl["lang"] not in ONLY:
                continue
            if tpl["lang"] in MANUAL or not runtime_ok(tpl):
                results["skip"].append(f"{tid} ({tpl['lang']})")
                continue
            work = self.tmp / tid
            work.mkdir()
            make_fixtures(work)
            if tpl["lang"] == "csharp" and os.environ.get("SHORTKEY_NUGET_OFFLINE"):
                (work / "nuget.config").write_text('<?xml version="1.0"?><configuration><packageSources>'
                                                   '<clear /></packageSources></configuration>')
            vars_ = {}
            if "url" in tpl["vars"]:
                vars_["url"] = self.url
            server = not tpl.get("autorun", True)
            if server:
                if "port" not in tpl["vars"]:
                    results["skip"].append(f"{tid} (no port var)")
                    continue
                port = free_port()
                vars_["port"] = port
            shortkey.t_run({"id": tid, "vars": vars_, "cwd": str(work), "run": False, "timeout": 300})
            path = work / "shortkey_out" / f"{tid}.{shortkey.EXT[tpl['lang']]}"
            code, _ = shortkey.render(tpl, vars_)   # also fills {{var}} in the template's run command
            cmd, note = shortkey.prepare(tpl, path, code, 300, work)      # builds via the binary cache
            if cmd is None:
                results["fail"].append(f"{tid}: {note}")
                continue
            ok, why = self.exercise([cmd + [str(a) for a in tpl.get("run_args", [])]], work, server,
                                    port if server else None)
            (results["pass"] if ok else results["fail"]).append(tid if ok else f"{tid}: {why}")
        self.maxDiff = None
        report = Path(os.environ.get("SHORTKEY_REPORT", self.tmp.parent / "shortkey_report.txt"))
        report.write_text(json.dumps(results, indent=1))
        print(f"\npassed {len(results['pass'])}, failed {len(results['fail'])}, skipped {len(results['skip'])}")
        if results["skip"]:
            print("skipped: " + ", ".join(results["skip"]))
        for f in results["fail"]:
            print("FAIL " + f[:1500])
        self.assertEqual(results["fail"], [])

    def exercise(self, steps, work, server, port):
        extra_args = []
        for i, cmd in enumerate(steps):
            last = i == len(steps) - 1
            if not last:
                p = subprocess.run(shortkey._exe(cmd), cwd=work, capture_output=True, text=True, timeout=300)
                if p.returncode:
                    return False, "build: " + (p.stdout + p.stderr)[-1200:]
                continue
            if not server:
                p = subprocess.run(shortkey._exe(cmd), cwd=work, capture_output=True, text=True, timeout=300,
                                   stdin=subprocess.DEVNULL)
                if p.returncode:
                    return False, f"exit {p.returncode}: " + (p.stdout + p.stderr)[-1200:]
                if not p.stdout.strip():
                    return False, "no output"
                return True, ""
            proc = subprocess.Popen(shortkey._exe(cmd), cwd=work, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
            try:
                deadline = time.time() + 120
                while time.time() < deadline:
                    if proc.poll() is not None:
                        return False, "server exited: " + proc.stdout.read()[-1200:]
                    try:
                        with urllib.request.urlopen(f"http://127.0.0.1:{port}/health", timeout=2) as r:
                            if r.status == 200 and b"ok" in r.read():
                                return True, ""
                    except Exception:
                        time.sleep(0.5)
                return False, "server never answered /health"
            finally:
                proc.kill()
                proc.wait()
        return False, "no steps"


if __name__ == "__main__":
    unittest.main()
