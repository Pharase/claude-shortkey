{
  "id": "py-find-files",
  "lang": "python",
  "family": "find-files",
  "desc": "Find files under a folder by glob pattern and minimum size; list largest first",
  "tags": ["find", "files", "search", "glob", "size", "large", "walk", "directory", "folder", "list"],
  "vars": {
    "root": {"default": "."},
    "pattern": {"default": "*"},
    "min_kb": {"default": 0, "type": "int"},
    "limit": {"default": 20, "type": "int"}
  }
}
---
from pathlib import Path

ROOT = Path({{root|q}})
PATTERN = {{pattern|q}}
MIN_BYTES = {{min_kb}} * 1024
LIMIT = {{limit}}

hits = []
for p in ROOT.rglob(PATTERN):
    try:
        if p.is_file() and p.stat().st_size >= MIN_BYTES:
            hits.append((p.stat().st_size, p))
    except OSError:
        pass
hits.sort(reverse=True)


def human(n):
    for unit in ("B", "KB", "MB", "GB"):
        if n < 1024:
            return f"{n:.0f}{unit}"
        n /= 1024
    return f"{n:.1f}TB"


print(f"{len(hits)} files match '{PATTERN}' under {ROOT}")
for size, p in hits[:LIMIT]:
    print(f"{human(size):>8}  {p}")
