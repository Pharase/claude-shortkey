"""ABL templates pass the structural linter (scripts/abl_lint.py), including with hostile values.

Run:  python3 -m unittest tests.test_abl_lint -v
"""
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "server"))
sys.path.insert(0, str(ROOT / "scripts"))
sys.path.insert(0, str(ROOT / "tests"))
import abl_lint  # noqa: E402
import shortkey  # noqa: E402
from test_escaping import hostile_values  # noqa: E402


class AblLint(unittest.TestCase):
    def test_templates_are_clean(self):
        for tid, t in shortkey.load_templates().items():
            if t["lang"] != "abl":
                continue
            for vals in ({}, hostile_values(t)):
                code, _ = shortkey.render(t, vals)
                self.assertEqual(abl_lint.lint(code, tid), [], tid)

    def test_linter_catches_real_mistakes(self):
        cases = {
            'x = 2\n': "does not end with a period",
            'DO i = 1 TO 3:\n  x = x + 1.\n': "not closed with END",
            'MESSAGE "a {b}".\n': "~{",
            'PUT UNFORMATTED {x}.\n': "include reference",
            'c = "open.\n': "string not closed",
            'x = 1.\nUSING Progress.Json.*.\n': "USING must come before",
            'END.\n': "END without an open block",
        }
        for code, expected in cases.items():
            problems = " | ".join(abl_lint.lint(code))
            self.assertIn(expected, problems, code)


if __name__ == "__main__":
    unittest.main()
