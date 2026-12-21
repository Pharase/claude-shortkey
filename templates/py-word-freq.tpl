{
  "id": "py-word-freq",
  "lang": "python",
  "family": "word-freq",
  "desc": "Word frequency / text statistics for a text file",
  "tags": ["word", "frequency", "count", "text", "statistics", "words", "top", "nlp", "analyze"],
  "vars": {
    "path": {"default": "input.txt"},
    "top": {"default": 20, "type": "int"},
    "min_len": {"default": 3, "type": "int"}
  }
}
---
import re
from collections import Counter

PATH = {{path|q}}
TOP = {{top}}
MIN_LEN = {{min_len}}

with open(PATH, encoding="utf-8", errors="replace") as f:
    text = f.read()
words = re.findall(r"[^\W\d_]+", text.lower())
lines = text.count("\n") + (1 if text and not text.endswith("\n") else 0)
print(f"chars={len(text)} lines={lines} words={len(words)} unique={len(set(words))}")
for w, n in Counter(w for w in words if len(w) >= MIN_LEN).most_common(TOP):
    print(f"{n:>6}  {w}")
