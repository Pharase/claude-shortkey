"""Trace: every template's output traces back to the template and its exact values.

Run:  python3 -m unittest tests.test_trace -v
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
sys.path.insert(0, str(ROOT / "server"))
import shortkey  # noqa: E402

# Values with characters that each language must escape differently.
TRICKY = "a $b #{c} 'd' \"e\" ~f {g} é 😀 \x1b[0m \\U0001f600 \\u{41} \\033"


def tricky_values(tpl):
    out = {}
    for name, spec in tpl["vars"].items():
        d = spec.get("default")
        if spec.get("type") == "int":
            out[name] = (d or 0) + 7
        elif spec.get("type") == "float":
            out[name] = (d or 0) + 1.5
        elif isinstance(d, str):
            out[name] = d + "_x" if not d else d.replace(".", "_x.", 1) if "." in d else d + "_x"
    return out


class TraceRoundTrip(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tpls = {k: v for k, v in shortkey.load_templates().items() if not v.get("universal")}

    def check(self, tid, values):
        t = self.tpls[tid]
        code, _ = shortkey.render(t, values)
        hit = shortkey.trace_code(code, t["lang"], self.tpls)
        self.assertIsNotNone(hit, f"{tid}: not traced")
        self.assertEqual(hit["tpl"]["id"], tid)
        self.assertEqual(hit["kind"], "exact", tid)
        expected = {k: v for k, v in t["_final"].items()}
        self.assertEqual(hit["vars"], expected, tid)

    def test_every_template_with_defaults(self):
        for tid in self.tpls:
            with self.subTest(tid):
                self.check(tid, {})

    def test_every_template_with_changed_values(self):
        for tid, t in self.tpls.items():
            with self.subTest(tid):
                self.check(tid, tricky_values(t))

    def test_special_characters_survive_every_language(self):
        """|q quoting is reversible: $, #{, quotes, ~, braces and non-ASCII come back intact."""
        for lang, tid in {"php": "php-grep-lines", "ruby": "rb-grep-lines",
                          "powershell": "ps-grep-lines", "abl": "abl-grep-lines", "kotlin": "kt-grep-lines",
                          "dart": "dart-grep-lines", "rust": "rs-grep-lines", "lua": "lua-grep-lines",
                          "csharp": "cs-grep-lines", "java": "java-grep-lines", "c": "c-grep-lines"}.items():
            with self.subTest(lang):
                var = "text" if lang == "abl" else "pattern"
                self.check(tid, {var: TRICKY})

    def test_edited_code_is_a_close_match(self):
        code, _ = shortkey.render(self.tpls["py-csv-summary"], {"path": "x.csv"})
        code = code.replace('print(f"rows: {len(rows)}")', 'print(f"rows: {len(rows)}")\nprint("extra line")')
        hit = shortkey.trace_code(code, "python", self.tpls)
        self.assertEqual((hit["tpl"]["id"], hit["kind"]), ("py-csv-summary", "edited"))

    def test_unrelated_code_has_no_match(self):
        code = "import random\nfor i in range(10):\n    print(random.choice('abc') * i)\n"
        self.assertIsNone(shortkey.trace_code(code, "python", self.tpls))

    def test_families(self):
        fam = shortkey.family_members("csv-summary", self.tpls)
        self.assertGreaterEqual(len(fam), 14)
        for lang, t in fam.items():
            self.assertEqual(t["family"], "csv-summary")


class Conversion(unittest.TestCase):
    def test_trace_to_another_language(self):
        code, _ = shortkey.render(shortkey.load_templates()["py-csv-summary"], {"path": "sales.csv"})
        out = shortkey.t_trace({"code": code, "to_lang": "rust"})
        self.assertIn('shortkey_run {"id": "rs-csv-summary", "vars": {"path": "sales.csv", "delimiter": ","}}', out)

    def test_missing_family_member_falls_back_to_universal(self):
        code, _ = shortkey.render(shortkey.load_templates()["py-sqlite-query"], {})
        out = shortkey.t_trace({"code": code, "to_lang": "go"})
        self.assertIn("go-universal", out)
        self.assertIn("shortkey_show py-sqlite-query", out)
        out = shortkey.t_run({"id": "py-sqlite-query", "to_lang": "rust"})
        self.assertIn("rs-universal", out)

    def test_run_with_to_lang(self):
        work = Path(tempfile.mkdtemp())
        try:
            (work / "input.txt").write_text("alpha beta beta gamma gamma gamma\n")
            out = shortkey.t_run({"id": "py-word-freq", "vars": {"top": 2}, "to_lang": "lua", "cwd": str(work)})
            self.assertIn("converted py-word-freq -> lua-word-freq", out)
            if shutil.which("lua") or shutil.which("lua5.4"):
                self.assertIn("gamma", out)
        finally:
            shutil.rmtree(work)

    def test_trace_file_path(self):
        work = Path(tempfile.mkdtemp())
        try:
            code, _ = shortkey.render(shortkey.load_templates()["kt-word-freq"], {"top": 5})
            (work / "wf.main.kts").write_text(code)
            out = shortkey.t_trace({"path": "wf.main.kts", "cwd": str(work)})
            self.assertIn("match: kt-word-freq [kotlin]", out)
            self.assertIn("top=5", out)
        finally:
            shutil.rmtree(work)


class UniversalTemplates(unittest.TestCase):
    def test_one_per_language_and_hidden_from_search(self):
        tpls = shortkey.load_templates()
        langs = {t["lang"] for t in tpls.values() if not t.get("universal")}
        for lang in langs:
            self.assertIsNotNone(shortkey.universal_for(lang, tpls), lang)
        self.assertTrue(all(not t.get("universal") for t in shortkey.get_index().docs.values()))

    def test_multiline_body_is_indented(self):
        body = 'total = 0\nfor a in args:\n    total += len(a)\nprint("chars:", total)'
        work = Path(tempfile.mkdtemp())
        try:
            out = shortkey.t_run({"id": "py-universal", "vars": {"body": body}, "args": ["ab", "cde"], "cwd": str(work)})
            self.assertIn("chars: 5", out)
            if shutil.which("go"):
                out = shortkey.t_run({"id": "go-universal", "cwd": str(work), "args": ["x"],
                                      "vars": {"imports": '"strings"', "body": 'fmt.Println(strings.ToUpper(args[0]))'}})
                self.assertIn("X", out)
        finally:
            shutil.rmtree(work)


class HookNudge(unittest.TestCase):
    def test_handwritten_template_code_is_not_relearned(self):
        home, work = Path(tempfile.mkdtemp()), Path(tempfile.mkdtemp())
        try:
            env = dict(os.environ, SHORTKEY_HOME=str(home))
            code, _ = shortkey.render(shortkey.load_templates()["py-word-freq"], {"path": "notes.txt"})
            f = work / "wf.py"
            f.write_text(code)
            for _ in range(4):
                p = subprocess.run([sys.executable, str(ROOT / "server" / "learn.py"), "hook"],
                                   input=json.dumps({"tool_name": "Write", "tool_input": {"file_path": str(f)},
                                                     "cwd": str(work)}),
                                   capture_output=True, text=True, env=env, timeout=60)
            out = json.loads(p.stdout)["hookSpecificOutput"]["additionalContext"]
            self.assertIn("matches template py-word-freq", out)
            self.assertIn('"path": "notes.txt"', out)
            self.assertFalse((home / "templates").exists() and list((home / "templates").glob("auto-*")))
        finally:
            shutil.rmtree(home)
            shutil.rmtree(work)


if __name__ == "__main__":
    unittest.main()
