"""End-to-end tests: talk to the MCP server over stdio like Claude would.

Run:  python3 -m unittest discover -s tests -v
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
import threading
import time
import unittest
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SERVER = ROOT / "server" / "shortkey.py"
sys.path.insert(0, str(ROOT / "server"))
import shortkey  # noqa: E402


class Client:
    def __init__(self, env):
        self.p = subprocess.Popen([sys.executable, str(SERVER)], stdin=subprocess.PIPE,
                                  stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                                  text=True, env=env, cwd=env["WORK"])
        self.n = 0

    def rpc(self, method, params=None, notify=False):
        msg = {"jsonrpc": "2.0", "method": method, "params": params or {}}
        if not notify:
            self.n += 1
            msg["id"] = self.n
        self.p.stdin.write(json.dumps(msg) + "\n")
        self.p.stdin.flush()
        if notify:
            return None
        return json.loads(self.p.stdout.readline())

    def call(self, name, **args):
        r = self.rpc("tools/call", {"name": name, "arguments": args})["result"]
        return r["content"][0]["text"], r["isError"]

    def close(self):
        self.p.stdin.close()
        self.p.wait(timeout=5)


GOOD = ('{"id": "gen-hello", "lang": "python", "desc": "Greet someone", '
        '"tags": ["hello", "greet", "print", "name", "console"], "vars": {"name": {"default": "world"}}}\n'
        "---\n```python\nprint('hello, ' + {{name|q}})\n```\n")
BAD_SYNTAX = GOOD.replace("print('hello, ' + {{name|q}})", "print('hello, ' + {{name|q}}")


class FakeModel(BaseHTTPRequestHandler):
    """OpenAI-compatible endpoint. Replies come from `script` in order (a small model that
    first makes a mistake, then fixes it when told what was wrong)."""
    script = []
    prompts = []
    headers_seen = []

    def do_POST(self):
        req = json.loads(self.rfile.read(int(self.headers["content-length"])))
        FakeModel.prompts.append(req)
        FakeModel.headers_seen.append(str(self.headers))
        reply = FakeModel.script.pop(0) if FakeModel.script else GOOD
        body = json.dumps({"choices": [{"message": {"content": reply}}]}).encode()
        self.send_response(200)
        self.send_header("content-type", "application/json")
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *a):
        pass


class ShortkeyTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = Path(tempfile.mkdtemp())
        cls.work = cls.tmp / "work"
        cls.work.mkdir()
        (cls.work / "data.csv").write_text("name,age,city\nann,31,Paris\nbob,25,Rome\ncy,40,Paris\n")
        (cls.work / "data.json").write_text(json.dumps({"items": [{"id": 1, "name": "a"}, {"id": 2, "name": "b"}]}))
        (cls.work / "input.txt").write_text("contact ann@x.com or bob@y.org\nERROR disk full\nann@x.com again\n")
        (cls.work / "my file.txt").write_text("x")
        cls.httpd = HTTPServer(("127.0.0.1", 0), FakeModel)
        threading.Thread(target=cls.httpd.serve_forever, daemon=True).start()
        env = dict(os.environ, SHORTKEY_HOME=str(cls.tmp / "home"), WORK=str(cls.work),
                   SHORTKEY_MODEL="fake", ANTHROPIC_API_KEY="YOUR_API_KEY", SHORTKEY_API_KEY="YOUR_API_KEY",
                   SHORTKEY_API_URL=f"http://127.0.0.1:{cls.httpd.server_port}/v1/chat/completions")
        cls.env = env
        cls.c = Client(env)
        r = cls.c.rpc("initialize", {"protocolVersion": "2025-06-18", "capabilities": {},
                                     "clientInfo": {"name": "test", "version": "0"}})
        assert r["result"]["serverInfo"]["name"] == "shortkey-code"
        cls.c.rpc("notifications/initialized", notify=True)

    @classmethod
    def tearDownClass(cls):
        cls.c.close()
        cls.httpd.shutdown()
        shutil.rmtree(cls.tmp)

    # --- protocol
    def test_tools_list(self):
        tools = self.c.rpc("tools/list")["result"]["tools"]
        self.assertEqual({t["name"] for t in tools},
                         {"shortkey_find", "shortkey_run", "shortkey_show", "shortkey_save",
                          "shortkey_generate", "shortkey_stats", "shortkey_learn", "shortkey_trace"})
        self.assertTrue(all("fn" not in t for t in tools))

    def test_unknown_method(self):
        self.assertEqual(self.c.rpc("nope/nope")["error"]["code"], -32601)

    # --- find
    def test_find(self):
        text, err = self.c.call("shortkey_find", task="summarize csv file", lang="py")
        self.assertFalse(err)
        self.assertTrue(text.startswith("py-csv-summary"), text)
        text, _ = self.c.call("shortkey_find", task="fetch json from api", lang="node")
        self.assertTrue(text.startswith("js-fetch-json"), text)
        text, _ = self.c.call("shortkey_find", task="quantum teleport", lang="python")
        self.assertIn("py-universal", text)          # no match: the language's universal skeleton
        text, _ = self.c.call("shortkey_find", task="quantum teleport")
        self.assertIn("no template", text)           # no language given: nothing to fall back to

    # --- run real templates offline
    def run_ok(self, tid, **kw):
        text, err = self.c.call("shortkey_run", id=tid, **kw)
        self.assertFalse(err, text)
        self.assertIn("exit 0", text, text)
        return text

    def test_run_csv(self):
        t = self.run_ok("py-csv-summary")
        self.assertIn("rows: 3", t)
        self.assertIn("age: numeric", t)

    def test_run_json_query(self):
        self.assertIn('"b"', self.run_ok("py-json-query", vars={"query": "items.*.name"}))

    def test_run_regex_and_grep_and_words(self):
        self.assertIn("3 matches, 2 unique", self.run_ok("py-regex-extract"))
        self.assertIn("1 matching lines", self.run_ok("js-grep-lines"))
        self.assertIn("words=", self.run_ok("py-word-freq"))

    def test_run_sqlite(self):
        t = self.run_ok("py-sqlite-query", vars={"rows": [["apple", 3], ["pear", 5]]})
        self.assertIn("inserted 2 rows", t)
        self.assertIn("pear", t)

    def test_run_rename_dry(self):
        self.assertIn("would rename: my file.txt -> my_file.txt", self.run_ok("py-batch-rename"))
        self.assertTrue((self.work / "my file.txt").exists())

    def test_run_shell(self):
        self.assertIn("files >=", self.run_ok("sh-find-large", vars={"min_size": "0k"}))
        sub = self.work / "proj"
        sub.mkdir(exist_ok=True)
        (sub / "a.txt").write_text("a")
        self.assertIn("created", self.run_ok("sh-backup-dir", vars={"src": "proj", "dest": "bk"}))

    def test_backup_deletes_only_its_own_old_backups(self):
        w = Path(self.env["WORK"]) / "backups"
        (w / "app").mkdir(parents=True)
        (w / "bk").mkdir()
        for name in ("app-20260101-120000", "app-data-20260101-120000", "app-2-20260101-120000"):
            (w / "bk" / f"{name}.tar.gz").write_text("x")
            os.utime(w / "bk" / f"{name}.tar.gz", (1e9, 1e9))
        self.run_ok("sh-backup-dir", vars={"src": "app", "dest": "bk", "keep": 1}, cwd=str(w))
        left = {p.name for p in (w / "bk").iterdir()}
        self.assertEqual(len(left), 3, left)
        self.assertNotIn("app-20260101-120000.tar.gz", left)

    def test_out_does_not_replace_other_files(self):
        w = Path(self.env["WORK"])
        (w / "mine.py").write_text("precious")
        call = {"id": "py-word-freq", "out": "mine.py", "run": False}
        text, err = self.c.call("shortkey_run", **call)
        self.assertTrue(err)
        self.assertIn("already exists", text)
        self.assertEqual((w / "mine.py").read_text(), "precious")
        self.assertFalse(self.c.call("shortkey_run", overwrite=True, **call)[1])
        self.assertFalse(self.c.call("shortkey_run", vars={"top": 3}, **call)[1])      # its own output
        self.assertNotIn(b"\r\n", (w / "mine.py").read_bytes())

    def test_timeout_also_stops_programs_started_by_the_program(self):
        code = "import subprocess, sys; subprocess.run([sys.executable, '-c', 'import time; time.sleep(30)'])"
        t = time.time()
        with self.assertRaises(subprocess.TimeoutExpired):
            shortkey._run([sys.executable, "-c", code], self.env["WORK"], 2)
        self.assertLess(time.time() - t, 6)

    def test_two_servers_count_in_the_same_stats(self):
        other = Client(self.env)
        try:
            runs = []
            for c in (self.c, other, self.c, other):
                c.call("shortkey_run", id="py-word-freq", run=False)
                runs.append(int(c.call("shortkey_stats")[0].split("runs: ")[1].split()[0]))
            self.assertEqual(runs, list(range(runs[0], runs[0] + 4)))
        finally:
            other.close()

    def test_program_output_in_any_language(self):
        (self.work / "thai.txt").write_text("สวัสดี สวัสดี โลก\n", encoding="utf-8")
        self.assertIn("โลก", self.run_ok("py-word-freq", vars={"path": "thai.txt"}))
        self.assertEqual(shortkey._text(b"a\r\nb"), "a\nb")
        self.assertEqual(shortkey._text(None), "")
        self.assertTrue(shortkey._text(b"caf\xe9").startswith("caf"))      # not UTF-8: no crash

    def test_run_cli_help(self):
        self.assertIn("usage: mytool", self.run_ok("py-cli-skeleton"))

    def test_server_not_autorun(self):
        text, err = self.c.call("shortkey_run", id="py-http-server", vars={"port": 9123})
        self.assertFalse(err)
        self.assertIn("not run. start with", text)

    def test_errors(self):
        text, err = self.c.call("shortkey_run", id="nope")
        self.assertTrue(err)
        text, err = self.c.call("shortkey_run", id="py-find-files", vars={"limit": "lots"})
        self.assertTrue(err)
        self.assertIn("must be int", text)

    # --- save / show / generate / stats
    def test_save_show(self):
        tpl = ('{"id": "py-add", "lang": "py", "desc": "add two numbers", "tags": ["add", "sum"],'
               ' "vars": {"a": {"type": "int"}, "b": {"default": 2, "type": "int"}}}\n---\nprint({{a}} + {{b}})\n')
        text, err = self.c.call("shortkey_save", template=tpl)
        self.assertFalse(err, text)
        self.assertIn("a*", text)  # required var marked
        text, err = self.c.call("shortkey_run", id="py-add")
        self.assertTrue(err)
        self.assertIn("missing required vars: a", text)
        self.assertIn("\n42", self.run_ok("py-add", vars={"a": 40}))
        text, _ = self.c.call("shortkey_show", id="py-add")
        self.assertIn("print(", text)
        bad = '{"id": "py-bad", "lang": "py", "vars": {}}\n---\nprint({{x}})\n'
        text, err = self.c.call("shortkey_save", template=bad)
        self.assertTrue(err)
        self.assertIn("not declared", text)

    def test_generate_via_fake_model(self):
        FakeModel.script[:] = [BAD_SYNTAX, GOOD]          # first answer broken, retry fixed
        FakeModel.prompts.clear()
        text, err = self.c.call("shortkey_generate", task="say hello", lang="python")
        self.assertFalse(err, text)
        self.assertEqual(len(FakeModel.prompts), 2)
        self.assertIn("rejected: the program has a syntax error", FakeModel.prompts[1]["messages"][0]["content"])
        self.assertEqual(FakeModel.prompts[0]["temperature"], 0)
        self.assertNotIn("YOUR_API_KEY", "".join(FakeModel.headers_seen))     # keys in the environment are never sent
        self.assertIn("gen-hello", text)
        self.assertIn("hello, Nok", self.run_ok("gen-hello", vars={"name": "Nok"}))

    def test_generate_rejects_invalid_twice(self):
        FakeModel.script[:] = [BAD_SYNTAX, BAD_SYNTAX.replace("gen-hello", "gen-bad")]
        text, err = self.c.call("shortkey_generate", task="say hello badly", lang="python")
        self.assertTrue(err)
        self.assertIn("Nothing was saved", text)
        text, _ = self.c.call("shortkey_show", id="gen-bad")
        self.assertIn("unknown template", text)

    def test_stats(self):
        self.run_ok("py-csv-summary")
        text, _ = self.c.call("shortkey_stats")
        self.assertIn("runs:", text)


class LauncherTest(unittest.TestCase):
    def test_launcher_starts_the_server(self):
        cmd = json.loads((ROOT / ".claude-plugin" / "plugin.json").read_text())["mcpServers"]["shortkey"]["command"]
        exe = cmd.replace("${CLAUDE_PLUGIN_ROOT}", str(ROOT))
        tmp = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, tmp)
        env = dict(os.environ, SHORTKEY_HOME=str(tmp / "home"))
        if os.name == "nt":
            exe += ".cmd"
            (tmp / "python3.bat").write_text("@exit /b 9009\n")     # like the Microsoft Store link
            env["PATH"] = os.pathsep.join([str(tmp), str(Path(sys.executable).parent), os.environ["SystemRoot"] + r"\System32"])
        else:
            self.assertTrue(os.access(exe, os.X_OK), "server/start must be executable")
        p = subprocess.run([exe], input=b'{"jsonrpc": "2.0", "id": 1, "method": "initialize"}\n', capture_output=True,
                           env=env, timeout=60)
        self.assertEqual(json.loads(p.stdout)["result"]["serverInfo"]["name"], "shortkey-code", p.stderr)


class TemplateLibraryTest(unittest.TestCase):
    """Every built-in template must parse, render with defaults, and be valid syntax."""

    def test_all_templates_valid(self):
        tpls = {}
        for f in sorted((ROOT / "templates").glob("*.tpl")):
            t = shortkey.parse_template(f.read_text(), str(f))
            self.assertEqual(f.stem, t["id"], "file name must equal id")
            tpls[t["id"]] = t
        self.assertGreaterEqual(len(tpls), 10)
        tmp = Path(tempfile.mkdtemp())
        try:
            for tid, t in tpls.items():
                code, _ = shortkey.render(t, {})
                path = tmp / f"{tid}.{shortkey.EXT[t['lang']]}"
                path.write_text(code)
                check = {"python": [sys.executable, "-m", "py_compile", str(path)],
                         "javascript": ["node", "--check", str(path)],
                         "bash": ["bash", "-n", str(path)],
                         "go": ["gofmt", "-e", str(path)]}.get(t["lang"])
                if check and shutil.which(check[0]):
                    r = subprocess.run([shutil.which(check[0])] + check[1:], capture_output=True, text=True)
                    self.assertEqual(r.returncode, 0, f"{tid}: {r.stderr}")
        finally:
            shutil.rmtree(tmp)


if __name__ == "__main__":
    unittest.main()
