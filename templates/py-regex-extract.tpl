{
  "id": "py-regex-extract",
  "lang": "python",
  "family": "regex-extract",
  "desc": "Extract regex matches from a text file (emails, urls, ids...) with counts",
  "tags": ["regex", "extract", "match", "pattern", "grep", "email", "url", "text", "parse", "log"],
  "vars": {
    "path": {"default": "input.txt"},
    "pattern": {"default": "[\\w.+-]+@[\\w-]+\\.[\\w.]+", "desc": "Python regex (default: emails)"},
    "group": {"default": 0, "type": "int"},
    "limit": {"default": 50, "type": "int"}
  }
}
---
import re
from collections import Counter

PATH = {{path|q}}
PATTERN = re.compile({{pattern|q}})
GROUP = {{group}}
LIMIT = {{limit}}

with open(PATH, encoding="utf-8", errors="replace") as f:
    text = f.read()
found = [m.group(GROUP) for m in PATTERN.finditer(text)]
counts = Counter(found)
print(f"{len(found)} matches, {len(counts)} unique")
for value, n in counts.most_common(LIMIT):
    print(f"{n:>5}  {value}")
