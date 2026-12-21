#!/usr/bin/env python3
"""Render templates to files, for checking them with a language's own tools.

    python3 scripts/render_templates.py --lang dart --out build/dart
    python3 scripts/render_templates.py --lang flutter --out my_app/lib/shortkey --hostile

--hostile fills string variables with characters that need escaping, to test |q.
Used by CI for `dart analyze` and `flutter analyze`. Stdlib only.
"""
import argparse
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "server"))
sys.path.insert(0, str(ROOT / "tests"))
import shortkey  # noqa: E402


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--lang", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--hostile", action="store_true")
    a = ap.parse_args()
    lang = shortkey.norm_lang(a.lang)
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    n = 0
    for tid, t in sorted(shortkey.load_templates().items()):
        if t["lang"] != lang:
            continue
        vals = {}
        if a.hostile:
            from test_escaping import hostile_values
            vals = hostile_values(t)
        code, _ = shortkey.render(t, vals)
        name = tid.replace("-", "_") + ("_hostile" if a.hostile else "")
        (out / f"{name}.{shortkey.EXT[lang]}").write_text(code, encoding="utf-8")
        n += 1
    print(f"rendered {n} {lang} templates to {out}")


if __name__ == "__main__":
    main()
