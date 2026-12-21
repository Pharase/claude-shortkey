{
  "id": "ts-grep-lines",
  "lang": "typescript",
  "family": "grep-lines",
  "desc": "TypeScript: print lines of a file matching a regex with line numbers",
  "tags": [
    "grep",
    "search",
    "lines",
    "filter",
    "regex",
    "file",
    "log",
    "find",
    "text"
  ],
  "vars": {
    "path": {
      "default": "input.txt"
    },
    "pattern": {
      "default": "error"
    },
    "ignore_case": {
      "default": 1,
      "type": "int"
    },
    "limit": {
      "default": 100,
      "type": "int"
    }
  }
}
---
import { readFileSync } from "node:fs";
const re = new RegExp({{pattern|q}}, {{ignore_case}} ? "i" : "");
const lines: string[] = readFileSync({{path|q}}, "utf8").split(/\r?\n/);
const hits = lines.map((l, i) => [i + 1, l] as const).filter(([, l]) => re.test(l));
console.log(`${hits.length} matching lines of ${lines.length}`);
for (const [n, l] of hits.slice(0, {{limit}})) console.log(`${String(n).padStart(6)}: ${l}`);
