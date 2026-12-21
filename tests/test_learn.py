"""Auto-learning: code seen often becomes a template; secrets are never stored.

Run:  python3 -m unittest tests.test_learn -v
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LEARN = ROOT / "server" / "learn.py"

SCRIPT = '''# Count lines in a log file that contain a word
import sys

PATH = "{path}"
WORD = "{word}"
LIMIT = {limit}

hits = 0
with open(PATH, encoding="utf-8") as f:
    for line in f:
        if WORD in line:
            hits += 1
print(f"{{hits}} lines contain {{WORD!r}}")
'''

SECRET = '''import urllib.request
API_KEY = "sk-abc123def456ghi789jkl012mno345"
URL = "https://api.example.com/v1/items"
req = urllib.request.Request(URL, headers={"Authorization": "Bearer " + API_KEY})
print(urllib.request.urlopen(req).status)
'''


class LearnTest(unittest.TestCase):
    def setUp(self):
        self.home = Path(tempfile.mkdtemp())
        self.work = Path(tempfile.mkdtemp())
        self.env = dict(os.environ, SHORTKEY_HOME=str(self.home), SHORTKEY_LEARN_MIN="3")

    def tearDown(self):
        shutil.rmtree(self.home)
        shutil.rmtree(self.work)

    def hook(self, payload):
        p = subprocess.run([sys.executable, str(LEARN), "hook"], input=json.dumps(payload),
                           capture_output=True, text=True, env=self.env, timeout=30)
        self.assertEqual(p.returncode, 0, p.stderr)

    def write_event(self, name, code):
        f = self.work / name
        f.write_text(code)
        self.hook({"tool_name": "Write", "tool_input": {"file_path": str(f), "content": code}, "cwd": str(self.work)})

    def templates(self):
        return sorted((self.home / "templates").glob("*.tpl")) if (self.home / "templates").exists() else []

    def test_learns_after_three_sightings_and_varies_changed_values(self):
        self.write_event("count_hits.py", SCRIPT.format(path="a.log", word="ERROR", limit=10))
        self.write_event("count_hits.py", SCRIPT.format(path="b.log", word="WARN", limit=10))
        self.assertEqual(self.templates(), [], "not learned before the 3rd sighting")
        (self.work / "c.log").write_text("x TIMEOUT\nok\nTIMEOUT again\n")
        script = self.work / "count_hits.py"
        script.write_text(SCRIPT.format(path="c.log", word="TIMEOUT", limit=10))
        # third sighting comes from running it (Bash hook)
        self.hook({"tool_name": "Bash", "tool_input": {"command": "cd /x && python3 count_hits.py"},
                   "cwd": str(self.work)})
        tpls = self.templates()
        self.assertEqual(len(tpls), 1)
        head, body = tpls[0].read_text().split("\n---\n", 1)
        meta = json.loads(head)
        self.assertTrue(meta["id"].startswith("auto-count-hits-"))
        self.assertEqual(set(meta["vars"]), {"path", "word"})          # LIMIT never changed: stays as is
        self.assertEqual(meta["vars"]["word"]["default"], "TIMEOUT")   # newest values are the defaults
        self.assertIn("{{path|q}}", body)
        self.assertIn("LIMIT = 10", body)
        self.assertIn('print(f"{hits} lines', body)                     # f-string left untouched

        # the learned template is found and runs through the normal tools
        sys.path.insert(0, str(ROOT / "server"))
        os.environ["SHORTKEY_HOME"] = str(self.home)
        import importlib
        import shortkey
        importlib.reload(shortkey)
        found = shortkey.t_find({"task": "count lines containing word in log", "lang": "python"})
        self.assertIn(meta["id"], found)
        out = shortkey.t_run({"id": meta["id"], "vars": {"word": "TIMEOUT"}, "cwd": str(self.work)})
        self.assertIn("2 lines contain 'TIMEOUT'", out)
        self.assertIn("seen 3x", shortkey.t_learn({"action": "list"}))

        # a 4th sighting with new values updates the same template
        self.write_event("count_hits.py", SCRIPT.format(path="d.log", word="FATAL", limit=10))
        meta2 = json.loads(self.templates()[0].read_text().split("\n---\n", 1)[0])
        self.assertEqual(meta2["vars"]["word"]["default"], "FATAL")
        self.assertEqual(meta2["learned_from"], 4)

        # forget removes it and stops future learning of this shape
        self.assertIn("forgot", shortkey.t_learn({"action": "forget", "id": meta["id"]}))
        self.assertEqual(self.templates(), [])
        for _ in range(3):
            self.write_event("count_hits.py", SCRIPT.format(path="e.log", word="X", limit=10))
        self.assertEqual(self.templates(), [])

    def test_never_learns_secrets(self):
        for _ in range(4):
            self.write_event("call_api.py", SECRET)
        self.assertEqual(self.templates(), [])
        db = self.home / "learn" / "observed.json"
        self.assertFalse(db.exists() and "sk-abc123" in db.read_text())

    def test_skips_generated_and_tiny_files(self):
        out = self.work / "shortkey_out"
        out.mkdir()
        for _ in range(4):
            f = out / "x.py"
            f.write_text(SCRIPT.format(path="a", word="b", limit=1))
            self.hook({"tool_name": "Write", "tool_input": {"file_path": str(f)}, "cwd": str(self.work)})
            self.write_event("tiny.py", "print(1)\n")
        self.assertEqual(self.templates(), [])

    def test_opt_out_and_bad_input(self):
        self.env["SHORTKEY_LEARN"] = "0"
        for _ in range(4):
            self.write_event("count_hits.py", SCRIPT.format(path="a.log", word="E", limit=1))
        self.assertEqual(self.templates(), [])
        p = subprocess.run([sys.executable, str(LEARN), "hook"], input="not json", capture_output=True,
                           text=True, env=self.env)
        self.assertEqual(p.returncode, 0)  # a broken payload must never break the session

    def test_other_languages(self):
        js = 'const fs = require("fs");\nconst FILE = "{f}";\nconst N = {n};\n' \
             'const lines = fs.readFileSync(FILE, "utf8").split("\\n");\nconsole.log(lines.slice(0, N).join("\\n"));\n'
        for f, n in (("a.txt", 3), ("b.txt", 5), ("c.txt", 7)):
            self.write_event("head.js", js.format(f=f, n=n))
        meta = json.loads(self.templates()[0].read_text().split("\n---\n", 1)[0])
        self.assertEqual(meta["lang"], "javascript")
        self.assertEqual(meta["vars"]["n"], {"default": 7, "type": "int"})
        self.assertEqual(meta["vars"]["file"]["default"], "c.txt")


if __name__ == "__main__":
    unittest.main()
