{
  "id": "js-grep-lines",
  "lang": "javascript",
  "family": "grep-lines",
  "desc": "Node: print lines of a file matching a regex, with line numbers and count",
  "tags": ["grep", "search", "lines", "filter", "regex", "file", "text", "log", "node", "find"],
  "vars": {
    "path": {"default": "input.txt"},
    "pattern": {"default": "error"},
    "ignore_case": {"default": 1, "type": "int"},
    "limit": {"default": 100, "type": "int"}
  }
}
---
import { readFileSync } from "node:fs";

const PATH = {{path|q}};
const RE = new RegExp({{pattern|q}}, {{ignore_case}} ? "i" : "");
const LIMIT = {{limit}};

const lines = readFileSync(PATH, "utf8").split(/\r?\n/);
const hits = [];
lines.forEach((l, i) => { if (RE.test(l)) hits.push(`${String(i + 1).padStart(6)}: ${l}`); });
console.log(`${hits.length} matching lines of ${lines.length}`);
console.log(hits.slice(0, LIMIT).join("\n"));
