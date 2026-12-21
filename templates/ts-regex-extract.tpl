{
  "id": "ts-regex-extract",
  "lang": "typescript",
  "family": "regex-extract",
  "desc": "TypeScript: extract regex matches (default: emails) from a file with counts",
  "tags": [
    "regex",
    "extract",
    "match",
    "pattern",
    "email",
    "url",
    "text",
    "parse",
    "log"
  ],
  "vars": {
    "path": {
      "default": "input.txt"
    },
    "pattern": {
      "default": "[\\w.+-]+@[\\w-]+\\.[\\w.]+"
    },
    "limit": {
      "default": 50,
      "type": "int"
    }
  }
}
---
import { readFileSync } from "node:fs";
const found = readFileSync({{path|q}}, "utf8").match(new RegExp({{pattern|q}}, "g")) ?? [];
const counts = new Map<string, number>();
for (const m of found) counts.set(m, (counts.get(m) ?? 0) + 1);
console.log(`${found.length} matches, ${counts.size} unique`);
[...counts].sort((a, b) => b[1] - a[1]).slice(0, {{limit}}).forEach(([m, n]) => console.log(`${String(n).padStart(5)}  ${m}`));
