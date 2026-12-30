"""Escaping audit: every template, filled with hostile values, is still valid code.

Each string variable gets a value full of characters that need escaping
(quotes, $, #{, ~, braces, backslash, non-ASCII). The rendered file is then
checked by that language's own syntax checker. Languages whose checker is not
installed are skipped. Also checks that every variable has a default.

Run:  python3 -m unittest tests.test_escaping -v
"""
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

HOSTILE = "😀a'b\"c $d #{e} ~f {g} \\h é ${i} `j`"
PS_PARSE = ("$e=$null; [void][System.Management.Automation.Language.Parser]::ParseFile('{path}',[ref]$null,[ref]$e);"
            " if ($e) {{ $e | ForEach-Object {{ $_.Message }}; exit 1 }}")


def checker(lang, path, work):
    """argv that exits 0 when `path` is valid syntax, or None if no checker is installed."""
    w = shutil.which
    table = {
        "javascript": w("node") and ["node", "--check", path],
        # Apps Script files are classic scripts (no modules): parse them the same way.
        "appsscript": w("node") and ["node", "-e", "new (require('vm').Script)(require('fs').readFileSync("
                                     "process.argv[1], 'utf8'), {filename: process.argv[1]})", path],
        "typescript": w("bun") and ["bun", "build", path, "--no-bundle", "--outdir", str(work / "bun_out")],
        "bash": w("bash") and ["bash", "-n", path],
        "php": w("php") and ["php", "-l", path],
        "ruby": w("ruby") and ["ruby", "-c", path],
        "c": w("gcc") and ["gcc", "-fsyntax-only", "-std=c11", path],
        "cpp": w("g++") and ["g++", "-fsyntax-only", "-std=c++17", path],
        "go": w("gofmt") and ["gofmt", "-e", path],
        "lua": (w("luac5.4") or w("luac")) and [w("luac5.4") or w("luac"), "-p", path],
        "r": w("Rscript") and ["Rscript", "-e", f"invisible(parse(file='{path}'))"],
        "powershell": w("pwsh") and ["pwsh", "-NoProfile", "-NonInteractive", "-Command", PS_PARSE.format(path=path)],
        "rust": w("rustc") and ["rustc", "--edition", "2021", "--emit=metadata", "-o", str(work / "x.rmeta"), path],
        "java": w("javac") and ["javac", "-d", str(work / "classes"), path],
    }
    return table.get(lang) or None


def hostile_values(tpl):
    vals = {}
    for name, spec in tpl["vars"].items():
        d = spec.get("default")
        if spec.get("type") in ("int", "float"):
            vals[name] = (d or 0) + 7
        elif isinstance(d, str) and any(f in tpl["body"] for f in (f"{{{{{name}|q}}}}", f"{{{{{name}|sh}}}}",
                                                                    f"{{{{{name}|jsonq}}}}")):
            vals[name] = HOSTILE
        elif isinstance(d, list):
            vals[name] = [[HOSTILE, 1]] if d == [] else [HOSTILE]
    return vals


class Escaping(unittest.TestCase):
    def test_every_variable_has_a_default(self):
        for tid, t in shortkey.load_templates().items():
            for name, spec in t["vars"].items():
                self.assertIn("default", spec, f"{tid}: var '{name}' has no default")

    def test_hostile_values_stay_valid_syntax(self):
        work = Path(tempfile.mkdtemp())
        checked, skipped, failures = 0, set(), []
        try:
            for tid, t in sorted(shortkey.load_templates().items()):
                if t.get("universal") or tid.startswith("auto-"):
                    continue
                code, _ = shortkey.render(t, hostile_values(t))
                path = work / f"{tid}.{shortkey.EXT[t['lang']]}"
                path.write_text(code, encoding="utf-8")
                if t["lang"] == "python":
                    try:
                        compile(code, str(path), "exec")
                        checked += 1
                    except SyntaxError as e:
                        failures.append(f"{tid}: {e}")
                    continue
                cmd = checker(t["lang"], str(path), work)
                if not cmd:
                    skipped.add(t["lang"])
                    continue
                p = subprocess.run(cmd, capture_output=True, text=True, timeout=120, cwd=str(work))
                checked += 1
                if p.returncode != 0:
                    failures.append(f"{tid}: {(p.stdout + p.stderr).strip()[:600]}")
        finally:
            shutil.rmtree(work, ignore_errors=True)
        print(f"\nsyntax-checked {checked} templates with hostile values; no checker for: {sorted(skipped)}")
        self.assertEqual(failures, [])


if __name__ == "__main__":
    unittest.main()
