{
  "id": "py-batch-rename",
  "lang": "python",
  "family": "batch-rename",
  "desc": "Batch rename files in a folder with a regex find/replace (dry run by default)",
  "tags": ["rename", "batch", "files", "bulk", "regex", "replace", "move", "filenames"],
  "vars": {
    "folder": {"default": "."},
    "find": {"default": "\\s+", "desc": "regex on file name"},
    "replace": {"default": "_"},
    "apply": {"default": 0, "type": "int", "desc": "1 = really rename, 0 = dry run"}
  }
}
---
import re
from pathlib import Path

FOLDER = Path({{folder|q}})
FIND = re.compile({{find|q}})
REPLACE = {{replace|q}}
APPLY = bool({{apply}})

changes = []
for p in sorted(FOLDER.iterdir()):
    if not p.is_file():
        continue
    new = FIND.sub(REPLACE, p.name)
    if new != p.name:
        changes.append((p, p.with_name(new)))

for old, new in changes:
    if new.exists():
        print(f"SKIP (exists) {old.name} -> {new.name}")
        continue
    print(f"{'RENAMED' if APPLY else 'would rename'}: {old.name} -> {new.name}")
    if APPLY:
        old.rename(new)
print(f"{len(changes)} file(s) {'renamed' if APPLY else 'to rename (dry run; set apply=1)'}")
