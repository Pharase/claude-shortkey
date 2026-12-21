{
  "id": "ts-find-files",
  "lang": "typescript",
  "family": "find-files",
  "desc": "TypeScript: find files under a folder by extension and minimum size, largest first",
  "tags": [
    "find",
    "files",
    "search",
    "size",
    "large",
    "walk",
    "directory",
    "folder",
    "list"
  ],
  "vars": {
    "root": {
      "default": "."
    },
    "ext": {
      "default": "",
      "desc": "e.g. .log; empty = all"
    },
    "min_kb": {
      "default": 0,
      "type": "int"
    },
    "limit": {
      "default": 20,
      "type": "int"
    }
  }
}
---
import { readdirSync, statSync } from "node:fs";
import { join, extname } from "node:path";
const hits: [number, string][] = [];
const walk = (d: string) => {
  for (const e of readdirSync(d, { withFileTypes: true })) {
    const p = join(d, e.name);
    if (e.isDirectory()) { if (e.name !== "node_modules" && e.name !== ".git") walk(p); }
    else if (!{{ext|q}} || extname(p) === {{ext|q}}) {
      const s = statSync(p).size;
      if (s >= {{min_kb}} * 1024) hits.push([s, p]);
    }
  }
};
walk({{root|q}});
hits.sort((a, b) => b[0] - a[0]);
console.log(`${hits.length} files`);
for (const [s, p] of hits.slice(0, {{limit}})) console.log(`${(s / 1024).toFixed(1).padStart(10)} KB  ${p}`);
