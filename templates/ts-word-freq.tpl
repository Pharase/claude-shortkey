{
  "id": "ts-word-freq",
  "lang": "typescript",
  "family": "word-freq",
  "desc": "TypeScript: word frequency and text stats for a file",
  "tags": [
    "word",
    "frequency",
    "count",
    "text",
    "statistics",
    "words",
    "top"
  ],
  "vars": {
    "path": {
      "default": "input.txt"
    },
    "top": {
      "default": 20,
      "type": "int"
    },
    "min_len": {
      "default": 3,
      "type": "int"
    }
  }
}
---
import { readFileSync } from "node:fs";
const text = readFileSync({{path|q}}, "utf8");
const words = text.toLowerCase().match(/\p{L}+/gu) ?? [];
const counts = new Map<string, number>();
for (const w of words) if (w.length >= {{min_len}}) counts.set(w, (counts.get(w) ?? 0) + 1);
console.log(`chars=${text.length} words=${words.length} unique=${new Set(words).size}`);
[...counts].sort((a, b) => b[1] - a[1]).slice(0, {{top}}).forEach(([w, n]) => console.log(`${String(n).padStart(6)}  ${w}`));
