"""Auto-learning: structural fingerprints, noise filters, parameterization, tags.

Run:  python3 -m unittest tests.test_learn -v
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
import timeit
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LEARN = ROOT / "server" / "learn.py"
sys.path.insert(0, str(ROOT / "server"))
import learn  # noqa: E402

SCRIPT = '''# Count lines in a log file that contain a word
import sys

PATH = "{path}"
WORD = "{word}"
LIMIT = {limit}

{hits} = 0
with open(PATH, encoding="utf-8") as f:
    for line in f:
        if WORD in line:
            {hits} += 1
print(f"{{{hits}}} lines contain {{WORD!r}}")
'''


def script(path="a.log", word="ERROR", limit=10, hits="hits"):
    return SCRIPT.format(path=path, word=word, limit=limit, hits=hits)


class LearnTest(unittest.TestCase):
    def setUp(self):
        self.home = Path(tempfile.mkdtemp())
        self.work = Path(tempfile.mkdtemp())
        (self.home / "learn").mkdir()
        (self.home / "learn" / "notice_shown").touch()
        self.env = dict(os.environ, SHORTKEY_HOME=str(self.home), SHORTKEY_LEARN_MIN="3")
        self._old = os.environ.get("SHORTKEY_HOME")
        os.environ["SHORTKEY_HOME"] = str(self.home)

    def tearDown(self):
        if self._old is None:
            os.environ.pop("SHORTKEY_HOME", None)
        else:
            os.environ["SHORTKEY_HOME"] = self._old
        shutil.rmtree(self.home)
        shutil.rmtree(self.work)

    def hook(self, payload):
        p = subprocess.run([sys.executable, "-S", str(LEARN), "hook"], input=json.dumps(payload),
                           capture_output=True, text=True, env=self.env, timeout=60)
        self.assertEqual(p.returncode, 0, p.stderr)
        return p.stdout

    def write_event(self, rel, code):
        f = self.work / rel
        f.parent.mkdir(parents=True, exist_ok=True)
        f.write_text(code, encoding="utf-8")
        return self.hook({"tool_name": "Write", "tool_input": {"file_path": str(f)}, "cwd": str(self.work)})

    def templates(self):
        d = self.home / "templates"
        return sorted(d.glob("auto-*.tpl")) if d.exists() else []

    def meta(self, i=0):
        head, body = self.templates()[i].read_text(encoding="utf-8").split("\n---\n", 1)
        return json.loads(head), body

    # ------------------------------------------------------------ learning
    def test_learns_from_three_separate_occasions(self):
        self.write_event("a/count_hits.py", script("a.log", "ERROR"))
        self.write_event("b/count_hits.py", script("b.log", "WARN", hits="n"))       # other local name
        self.assertEqual(self.templates(), [], "not learned before the 3rd occasion")
        (self.work / "c.log").write_text("x TIMEOUT\nok\nTIMEOUT again\n")
        (self.work / "c").mkdir()
        (self.work / "c" / "count_hits.py").write_text(script("c.log", "TIMEOUT", hits="matches"))
        self.hook({"tool_name": "Bash", "tool_input": {"command": "python3 c/count_hits.py"}, "cwd": str(self.work)})
        self.assertEqual(len(self.templates()), 1, "different local names: same structure, one template")
        meta, body = self.meta()
        self.assertTrue(meta["id"].startswith("auto-count-hits-"))
        self.assertEqual(set(meta["vars"]), {"path", "word"})          # LIMIT never changed: stays as is
        self.assertEqual(meta["vars"]["word"]["default"], "TIMEOUT")   # newest values are the defaults
        self.assertIn("{{path|q}}", body)
        self.assertIn("LIMIT = 10", body)
        self.assertIn("VARS: path (str, file or folder path)", body)  # constraint header for local models
        self.assertIn("RETURNS:", body)
        self.assertTrue(5 <= len(meta["tags"]) <= 8, meta["tags"])
        self.assertIn("count", meta["tags"])
        self.assertIn("Count lines in a log file", meta["desc"])

        import importlib
        import shortkey
        importlib.reload(shortkey)
        for query in ("count lines containing word in log", "count hits in a log file"):
            self.assertIn(meta["id"], shortkey.t_find({"task": query, "lang": "python"}), query)
        call = {"id": meta["id"], "vars": {"word": "TIMEOUT"}, "cwd": str(self.work)}
        self.assertIn("not approved", shortkey.t_run(call))            # no client to ask: refused
        shortkey.approve(shortkey.load_templates()[meta["id"]])
        out = shortkey.t_run(call)
        self.assertIn("2 lines contain 'TIMEOUT'", out)
        self.assertIn("seen 3x", shortkey.t_learn({"action": "list"}))

        # a 4th occasion with new values updates the same template
        self.write_event("d/count_hits.py", script("d.log", "FATAL"))
        meta2, _ = self.meta()
        self.assertEqual(meta2["vars"]["word"]["default"], "FATAL")
        self.assertIn("seen 4x", shortkey.t_learn({"action": "list"}))

        # forget removes it and stops future learning of this shape
        self.assertIn("forgot", shortkey.t_learn({"action": "forget", "id": meta["id"]}))
        self.assertEqual(self.templates(), [])
        for d in "efg":
            self.write_event(f"{d}/count_hits.py", script("e.log", "X"))
        self.assertEqual(self.templates(), [])

    def test_one_template_per_shape_and_forget_removes_all_of_it(self):
        ids = {learn.observe(self.work / f"n{i}.py", script(), "python", now=1e9 + i * 9999) for i in range(6)} - {None}
        self.assertEqual(len(ids), 1)                    # other file names do not make more templates
        tid = ids.pop()
        first = self.templates()[0].read_bytes()
        import importlib
        import shortkey
        importlib.reload(shortkey)
        shortkey.approve(shortkey.load_templates()[tid])
        learn.observe(self.work / "n9.py", script(), "python", now=2e9)
        shortkey.invalidate_templates()
        self.assertFalse(shortkey.needs_approval(shortkey.load_templates()[tid]))
        self.assertEqual(self.templates()[0].read_bytes(), first)      # same code again: no new approval
        # left over from before 0.6.4: a second template for the same shape
        (self.home / "templates" / f"auto-other-{tid[-6:]}.tpl").write_bytes(first)
        self.assertIn("forgot", learn.forget(f"auto-other-{tid[-6:]}"))
        self.assertEqual(self.templates(), [])
        self.assertEqual(learn.load_records(), {})
        self.assertIsNone(learn.observe(self.work / "n1.py", script(), "python"))
        self.assertIn("nothing learned", learn.forget("../../x"))

    def test_records_of_older_versions_are_kept(self):
        learn.observe(self.work / "a.py", script(), "python")
        fp, e = next(iter(learn.load_records().items()))
        old = self.home / "learn" / "observed.json"
        shutil.rmtree(self.home / "learn" / "seen")
        old.write_text(json.dumps({"seen": {fp: e}, "ignored": ["f" * 16]}))
        self.assertEqual(learn.load_records(), {fp: e})
        self.assertFalse(old.exists())
        self.assertEqual(json.loads((self.home / "learn" / "ignored.json").read_text()), ["f" * 16])

    def test_damaged_or_locked_files_are_not_overwritten(self):
        f = self.home / "approved.json"
        f.write_text('{"a": ')
        self.assertEqual(learn.read_json(f, {}), {})
        self.assertEqual([p.read_text() for p in self.home.glob("approved.json.damaged-*")], ['{"a": '])
        f.mkdir()                                        # exists but cannot be read
        with self.assertRaises(OSError):
            learn.read_json(f, {})

    @unittest.skipUnless(learn.which("bash"), "needs bash")
    def test_bash_syntax_check_takes_any_language(self):
        self.assertTrue(learn.syntax_ok("if true; then\n  echo 'สวัสดี'\nfi\n", "bash"))
        self.assertFalse(learn.syntax_ok("if true; then\n  echo 'สวัสดี'\n", "bash"))

    def test_secrets_without_quotes_in_shell_scripts(self):
        def secret(code):
            return learn.looks_secret(code, *learn.split_literals(code, "bash"), "bash")
        for code in ("export DB_PASSWORD=YOUR_PASSWORD", "API_KEY=YOUR_API_KEY", "x --token=YOUR_TOKEN", "x --password YOUR_PASSWORD",
                     "x --api-key 'YOUR_API_KEY'",
                     "curl -u admin:YOUR_PASSWORD http://x", "curl -H 'X-Api-Key: YOUR_API_KEY' http://x"):
            self.assertTrue(secret(code), code)
        for code in ("PASSWORD=$1", "TOKEN_FILE=/run/token", "docker run -u 1000:1000 x", "sort -u a:b", "x --token $T"):
            self.assertFalse(secret(code), code)

    def test_learned_template_keeps_non_ascii_text(self):
        for d in "abc":
            self.write_event(f"{d}/count_hits.py", script(word="สวัสดี é"))
        self.assertIn("สวัสดี é".encode("utf-8"), self.templates()[0].read_bytes())

    def test_server_reads_utf8_and_survives_bad_bytes(self):
        call = {"jsonrpc": "2.0", "id": 1, "method": "tools/call",
                "params": {"name": "shortkey_trace", "arguments": {"code": "x", "lang": "สวัสดี"}}}
        p = subprocess.run([sys.executable, str(ROOT / "server" / "shortkey.py")], env=self.env, timeout=60,
                           input=b"\xff\n" + json.dumps(call, ensure_ascii=False).encode("utf-8"), capture_output=True)
        bad, good = map(json.loads, p.stdout.splitlines())
        self.assertEqual(bad["error"]["code"], -32700)
        self.assertIn("สวัสดี", good["result"]["content"][0]["text"])

    def test_user_is_told_once_before_anything_is_recorded(self):
        (self.home / "learn" / "notice_shown").unlink()
        self.env["SHORTKEY_LEARN"] = "0"
        self.assertEqual(self.write_event("a/count_hits.py", script()), "")
        self.env["SHORTKEY_LEARN"] = "1"
        msg = json.loads(self.write_event("a/count_hits.py", script()))["systemMessage"]
        self.assertIn("SHORTKEY_LEARN=0", msg)
        self.assertEqual(learn.load_records(), {})
        self.assertEqual(self.write_event("a/count_hits.py", script()), "")
        self.assertEqual(len(learn.load_records()), 1)

    def git_bash(self):
        if os.name != "nt":
            return shutil.which("bash")
        core = subprocess.run(["git", "--exec-path"], capture_output=True, text=True, check=True).stdout.strip()
        return str(Path(core).parents[2] / "bin" / "bash.exe")      # Claude Code uses Git Bash; PATH may have WSL's bash first

    def test_user_is_told_once_when_python_is_missing(self):
        tools = self.work / "tools"
        tools.mkdir()
        if os.name != "nt":                                         # Git Bash brings its own tools and has no Python
            for t in ("dirname", "mkdir"):
                (tools / t).symlink_to(shutil.which(t))
        bash, env = self.git_bash(), dict(self.env, PATH=str(tools))
        out = [subprocess.run([bash, (ROOT / "server" / "learn-hook").as_posix()], input="{}", capture_output=True,
                              text=True, env=env, timeout=60) for _ in range(2)]
        self.assertIn("needs Python 3.9", json.loads(out[0].stdout)["systemMessage"])
        self.assertEqual([p.returncode for p in out], [0, 0])
        self.assertEqual(out[1].stdout, "")

    def test_plugin_hook_command_skips_a_broken_python3(self):
        cmd = json.loads((ROOT / "hooks" / "hooks.json").read_text())["hooks"]["PostToolUse"][0]["hooks"][0]["command"]
        fake = self.work / "bin" / "python3"
        fake.parent.mkdir()
        fake.write_bytes(b"#!/bin/sh\nexit 49\n")                     # like the Microsoft Store link
        fake.chmod(0o755)
        f = self.work / "count_hits.py"
        f.write_text(script(), encoding="utf-8")
        self.env["PATH"] = os.pathsep.join([str(fake.parent), str(Path(sys.executable).parent), self.env["PATH"]])
        bash = self.git_bash()
        run = self.work / "run.sh"                                  # a file: Python and Git Bash quote "-c" differently
        run.write_text(cmd.replace("${CLAUDE_PLUGIN_ROOT}", ROOT.as_posix()))
        p = subprocess.run([bash, run.as_posix()], env=self.env,
                           input=json.dumps({"tool_name": "Write", "tool_input": {"file_path": str(f)}, "cwd": str(self.work)}),
                           capture_output=True, text=True, timeout=60)
        self.assertEqual(p.returncode, 0, p.stderr)
        self.assertIn("count_hits", learn.list_learned())

    def test_user_approves_a_learned_template_before_its_first_run(self):
        for d in "abc":
            self.write_event(f"{d}/count_hits.py", script(path=str(self.work / "x.log").replace("\\", "/")))
        (self.work / "x.log").write_text("ERROR\n")
        tid = self.meta()[0]["id"]
        self.env["SHORTKEY_RELOAD_SECONDS"] = "0"
        p = subprocess.Popen([sys.executable, str(ROOT / "server" / "shortkey.py")], env=self.env, stdin=subprocess.PIPE,
                             stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
        self.addCleanup(p.stdout.close)
        self.addCleanup(p.wait, 30)
        self.addCleanup(p.stdin.close)

        def put(**m):
            p.stdin.write(json.dumps(dict(m, jsonrpc="2.0")).encode() + b"\n")
            p.stdin.flush()

        def get():
            return json.loads(p.stdout.readline())

        def run(n):
            put(id=n, method="tools/call", params={"name": "shortkey_run", "arguments": {"id": tid, "cwd": str(self.work)}})
            return get()

        def text(m):
            return m["result"]["content"][0]["text"]

        put(id=1, method="initialize", params={"capabilities": {"elicitation": {}}})
        get()
        q = run(2)                                                      # declined: not run, asked again next time
        self.assertEqual(q["method"], "elicitation/create")
        self.assertIn("if WORD in line", q["params"]["message"])        # the user sees the code
        put(id=q["id"], result={"action": "decline"})
        self.assertIn("did not approve", text(get()))
        self.assertFalse((self.work / "shortkey_out").exists())         # nothing is written before the answer

        q = run(3)                                                      # tool call cancelled while asking: no hang
        put(id=4, method="ping")
        self.assertEqual(get()["id"], 4)
        put(id=5, method="tools/list")                                  # waits its turn, is not lost
        put(id=55, method="tools/list")                                 # cancelled while waiting: dropped
        put(method="notifications/cancelled", params={"requestId": 55})
        batch = [{"method": "notifications/cancelled", "params": {"requestId": 3}}, {"id": 56, "method": "ping"}]
        p.stdin.write(json.dumps(batch).encode() + b"\n")
        p.stdin.flush()
        self.assertIn("did not approve", text(get()))
        self.assertEqual([get()["id"], get()["id"]], [5, 56])
        put(id=q["id"], result={"action": "accept"})                    # a late answer approves nothing

        q = run(6)
        self.assertEqual(q["method"], "elicitation/create")
        put(id=q["id"], result={"action": "accept", "content": {}})
        self.assertIn("1 lines contain", text(get()))
        self.assertIn("1 lines contain", text(run(7)))                  # approved: not asked again

        f = self.templates()[0]                                         # changed code: asked again
        f.write_bytes(f.read_bytes().replace(b"lines contain", b"lines have"))
        q = run(8)
        self.assertEqual(q["method"], "elicitation/create")
        put(id=q["id"], result={"action": "cancel"})
        self.assertIn("did not approve", text(get()))

    def test_programs_come_from_path_not_from_the_open_project(self):
        name = "zz-planted" + (".bat" if os.name == "nt" else "")
        f = self.work / name
        f.write_text("@echo planted\n" if os.name == "nt" else "#!/bin/sh\n")
        f.chmod(0o755)
        old_cwd, old_path = os.getcwd(), os.environ["PATH"]
        os.chdir(self.work)
        try:
            self.assertIsNone(learn.which("zz-planted"))
            os.environ["PATH"] = os.pathsep.join([".", old_path])
            self.assertIsNone(learn.which("zz-planted"))
            os.environ["PATH"] = os.pathsep.join([str(self.work), old_path])
            self.assertEqual(Path(learn.which("zz-planted")).stem, "zz-planted")
        finally:
            os.chdir(old_cwd)
            os.environ["PATH"] = old_path

    def test_scripts_found_in_bash_commands(self):
        for cmd, want in (("python3 x.py", ["x.py"]), ('python3 -u "my x.py" --n 1', ["my x.py"]), ("python 'x.py'", ["x.py"]),
                          ("./x.py", ["./x.py"]), ("cd a && ../b/x.sh | sort", ["../b/x.sh"]), ("python3.11 x.py", ["x.py"]),
                          ("C:/Python313/python.exe x.py", ["x.py"]), ("node a.js; ruby b.rb", ["a.js", "b.rb"]),
                          ("cat x.py", []), ("ls ./x.py", []), ("mypython x.py", []), ("echo 'python3'", [])):
            self.assertEqual([next(g for g in m.groups() if g) for m in learn.RUN_CMD.finditer(cmd)], want, cmd)

    def test_files_saved_at_the_same_moment_are_all_recorded(self):
        procs = []
        for i in range(8):
            f = self.work / f"r{i}.py"
            f.write_text("import os\n" + "".join(f"x{j} = os.getcwd()\n" for j in range(5 + i)))
            p = subprocess.Popen([sys.executable, "-S", str(LEARN), "hook"], stdin=subprocess.PIPE, env=self.env)
            procs.append((p, {"tool_name": "Write", "tool_input": {"file_path": str(f)}, "cwd": str(self.work)}))
        for p, event in procs:
            p.stdin.write(json.dumps(event).encode())
            p.stdin.close()
        for p, _ in procs:
            p.wait(60)
        self.assertEqual(len(learn.load_records()), 8)

    def test_lock_is_free_again_after_a_crash(self):
        code = "import learn, time\nwith learn.locked():\n    print('held', flush=True)\n    time.sleep(60)"
        p = subprocess.Popen([sys.executable, "-c", code], stdout=subprocess.PIPE, env=self.env, cwd=str(ROOT / "server"))
        self.assertIn(b"held", p.stdout.readline())
        with open(self.home / "learn" / "lock", "r+") as f, self.assertRaises((BlockingIOError, PermissionError)):
            learn._try_lock(f.fileno())
        p.kill()
        p.wait()
        p.stdout.close()
        t = time.time()
        with learn.locked():
            self.assertLess(time.time() - t, 2)

    def test_approvals_at_the_same_moment_are_all_kept(self):
        code = ("import shortkey, sys\nold = shortkey._approvals\nimport time\n"
                "def slow():\n    d = old(); time.sleep(0.1); return d\nshortkey._approvals = slow\n"
                "print('ready', flush=True)\nsys.stdin.readline()\n"
                "shortkey.approve({'id': sys.argv[1], 'body': '', 'vars': {}, 'lang': 'python'})")
        procs = [subprocess.Popen([sys.executable, "-c", code, f"auto-{i}"], stdin=subprocess.PIPE,
                                  stdout=subprocess.PIPE, env=self.env, cwd=str(ROOT / "server")) for i in range(4)]
        for p in procs:
            self.assertIn(b"ready", p.stdout.readline())
        for p in procs:
            p.stdin.write(b"go\n")
            p.stdin.close()
        for p in procs:
            self.assertEqual(p.wait(60), 0)
            p.stdout.close()
        self.assertEqual(len(json.loads((self.home / "approved.json").read_text())), 4)

    def test_edit_run_loop_on_one_file_is_one_occasion(self):
        for i in range(6):   # Claude writes, edits and runs the same file in one session
            self.write_event("loop/count_hits.py", script(f"{i}.log", f"W{i}"))
        self.assertEqual(self.templates(), [])
        self.assertIn("candidate 1/3", learn.list_learned())
        # the same file on separate days does count
        f = self.work / "loop" / "count_hits.py"
        for day in (1, 2):
            learn.observe(f, script("x.log", "Y"), "python", now=time.time() + day * 86400)
        self.assertEqual(len(self.templates()), 1)

    def test_structural_fingerprint(self):
        a = "import os, sys\nfor root, dirs, files in os.walk('/a'):\n    for n in files:\n        print(os.path.join(root, n))\n"
        b = "import sys\nimport os\n# list files\nfor r, ds, fs in os.walk(\"/b\"):\n    for x in fs:\n        print(os.path.join(r, x))\n"
        c = b.replace("os.path.join", "os.path.relpath")
        self.assertEqual(learn.fingerprint(a, "python"), learn.fingerprint(b, "python"))
        self.assertNotEqual(learn.fingerprint(b, "python"), learn.fingerprint(c, "python"))
        js1 = 'const fs = require("fs");\nconst FILE = "a";\nfor (const line of fs.readFileSync(FILE, "utf8").split("\\n")) {\n  console.log(line);\n}\n'
        js2 = js1.replace("FILE", "p").replace("line", "l")
        self.assertEqual(learn.fingerprint(js1, "javascript"), learn.fingerprint(js2, "javascript"))
        php1 = '<?php\n$path = "a.txt";\n$n = count(file($path));\necho $n;\n'
        php2 = '<?php\n$f = "b.txt";\n$total = count(file($f));\necho $total;\n'
        self.assertEqual(learn.fingerprint(php1, "php"), learn.fingerprint(php2, "php"))

    def test_fingerprint_is_fast(self):
        def best(copies):        # compared with itself: milliseconds depend on how busy the computer is
            return min(timeit.repeat(lambda: learn.fingerprint(script() * copies, "python"), number=1, repeat=10))
        self.assertLess(best(60) / best(15), 10)      # 4x the code: about 4x the time, not 16x

    # ------------------------------------------------------------ parameterization
    def test_paths_urls_flags_and_ports_become_vars_even_when_constant(self):
        code = '''import subprocess
import urllib.request

URL = "https://api.example.com/v1/items"
OUT = "/var/data/items.json"
PORT = 8080
RETRIES = 3

body = urllib.request.urlopen(URL).read()
open(OUT, "wb").write(body)
subprocess.run(["rsync", "--archive", OUT, "backup:/srv/"], check=True)
print("saved", len(body), "bytes; serving on", PORT, "after", RETRIES)
'''
        for d in "abc":
            self.write_event(f"{d}/sync_items.py", code)
        meta, body = self.meta()
        v = meta["vars"]
        self.assertEqual(v["url"]["desc"], "URL")
        self.assertEqual(v["out"]["desc"], "file or folder path")
        self.assertEqual(v["port"], {"default": 8080, "type": "int", "desc": "port number"})
        self.assertIn("command-line flag", [x["desc"] for x in v.values()])
        self.assertIn("RETRIES = 3", body)                 # constant, not a port: stays hard-coded
        self.assertNotIn("subprocess", [k for k in v])
        self.assertIn("http", meta["tags"])

    def test_same_value_in_two_places_is_one_var(self):
        code = 'import shutil\n\nSRC = "in/report.csv"\nshutil.copy("in/report.csv", "out/report.csv")\nprint("copied", "in/report.csv")\nprint("done")\nprint("ok")\n'
        for d in "abc":
            self.write_event(f"{d}/copy_report.py", code)
        meta, body = self.meta()
        self.assertEqual(body.count("{{src|q}}"), 3)

    # ------------------------------------------------------------ noise & secrets
    def test_never_learns_secrets(self):
        bodies = [
            'import urllib.request\nAPI_KEY = "sk-xxxxxxxxxxxxxxxxxxxxxxxx"\nURL = "https://x.io"\nprint(1)\nprint(2)\n',
            'import requests\nTOKEN = "eyJxxxxxxxxxxxx.eyJxxxxxxxxxxxx.xxxxxxxxxxxx"\nprint(1)\nprint(2)\nprint(3)\n',
            'import psycopg2\nDB = "postgres://user:YOUR_PASSWORD@localhost:5432/app"\nconn = psycopg2.connect(DB)\nprint(conn)\nprint(1)\n',
            'import os\npassword = "YOUR_PASSWORD"\nprint(len(password))\nprint(1)\nprint(2)\n',
        ]
        for i, code in enumerate(bodies):
            for d in "abc":
                self.write_event(f"{d}/s{i}.py", code)
        self.assertEqual(self.templates(), [])
        text = json.dumps(learn.load_records())
        for needle in ("sk-xxxx", "eyJxxxx", "YOUR_PASSWORD"):
            self.assertNotIn(needle, text)

    def test_secret_in_code_that_matches_a_template_is_not_repeated(self):
        import shortkey
        tpl = shortkey.load_templates()["py-word-freq"]
        for path, noted in (("notes.txt", True), ("https://user:YOUR_PASSWORD@localhost/x", False)):
            code, _ = shortkey.render(tpl, {"path": path})
            out = self.write_event("wf.py", code)
            self.assertEqual("matches template" in out, noted, out)
            self.assertNotIn("YOUR_PASSWORD", out)

    def test_link_into_a_skipped_folder_is_not_learned(self):
        real = self.work / "node_modules" / "pkg"
        real.mkdir(parents=True)
        (real / "x.py").write_text(script())
        try:
            (self.work / "x.py").symlink_to(real / "x.py")
        except OSError:
            self.skipTest("no permission to create links")
        self.hook({"tool_name": "PowerShell", "tool_input": {"command": "python3 x.py"}, "cwd": str(self.work)})
        self.assertEqual(learn.list_learned(), "nothing observed yet")

    def test_scripts_run_with_the_powershell_tool_are_seen(self):
        (self.work / "y.py").write_text(script())
        self.hook({"tool_name": "PowerShell", "tool_input": {"command": f"python .{os.sep}y.py"}, "cwd": str(self.work)})
        self.assertEqual(len(learn.load_records()), 1)

    def test_syntax_invalid_code_is_not_learned(self):
        bad = script().replace("for line in f:", "for line in f")      # missing colon
        for d in "abc":
            self.write_event(f"{d}/broken.py", bad)
        self.assertEqual(self.templates(), [])
        self.assertIn("syntax check failed", learn.list_learned())
        bad_js = 'const x = [1, 2;\nconsole.log(x);\nconsole.log(1);\nconsole.log(2);\nconsole.log(3);\n'
        for d in "abc":
            self.write_event(f"{d}/broken.js", bad_js)
        self.assertEqual(self.templates(), [])

    def test_skips_generated_tiny_and_opt_out(self):
        out = self.work / "shortkey_out"
        for d in "abc":
            self.write_event(f"shortkey_out/{d}.py", script())
            self.write_event(f"{d}/tiny.py", "print(1)\n")
        self.assertEqual(self.templates(), [])
        self.env["SHORTKEY_LEARN"] = "0"
        for d in "abc":
            self.write_event(f"{d}/count_hits.py", script())
        self.assertEqual(self.templates(), [])
        p = subprocess.run([sys.executable, "-S", str(LEARN), "hook"], input="not json", capture_output=True,
                           text=True, env=self.env)
        self.assertEqual(p.returncode, 0)  # a broken payload must never break the session

    def test_other_languages(self):
        js = ('const fs = require("fs");\nconst FILE = "{f}";\nconst N = {n};\n'
              'const lines = fs.readFileSync(FILE, "utf8").split("\\n");\nconsole.log(lines.slice(0, N).join("\\n"));\n')
        for d, f, n in (("a", "a.txt", 3), ("b", "b.txt", 5), ("c", "c.txt", 7)):
            self.write_event(f"{d}/head.js", js.format(f=f, n=n))
        meta, body = self.meta()
        self.assertEqual(meta["lang"], "javascript")
        self.assertEqual(meta["vars"]["n"], {"default": 7, "type": "int", "desc": "value that changed between runs"})
        self.assertEqual(meta["vars"]["file"]["default"], "c.txt")
        self.assertTrue(body.split("\n---\n")[-1].startswith("// shortkey learned template"))

    def test_apps_script_is_marked_untested_with_its_entry(self):
        gs = ('const SHEET = "{s}";\nconst LIMIT = {n};\n\nfunction header_(sh) {{\n  return sh.getRange(1, 1).getValue();\n}}\n\n'
              'function logTop() {{\n  const sh = SpreadsheetApp.getActiveSpreadsheet().getSheetByName(SHEET);\n'
              '  console.log(header_(sh), sh.getLastRow(), LIMIT);\n}}\n')
        for d, sheet, n in (("a", "One", 3), ("b", "Two", 5), ("c", "Three", 7)):
            self.write_event(f"{d}/Top.gs", gs.format(s=sheet, n=n))
        meta, _ = self.meta()
        self.assertEqual(meta["lang"], "appsscript")
        self.assertTrue(meta["untested"])
        self.assertEqual(meta["entry"], "logTop")

    def test_shebang_stays_first(self):
        code = "#!/usr/bin/env python3\n" + script()
        for d in "abc":
            self.write_event(f"{d}/count_hits.py", code)
        _, body = self.meta()
        self.assertTrue(body.startswith("#!/usr/bin/env python3\n# shortkey learned template"))


if __name__ == "__main__":
    unittest.main()
