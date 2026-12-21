{
  "id": "ts-batch-rename",
  "lang": "typescript",
  "family": "batch-rename",
  "desc": "TypeScript: batch rename files in a folder by text find/replace (dry run by default)",
  "tags": [
    "rename",
    "batch",
    "files",
    "bulk",
    "replace",
    "move",
    "filenames"
  ],
  "vars": {
    "folder": {
      "default": "."
    },
    "find": {
      "default": " "
    },
    "replace": {
      "default": "_"
    },
    "apply": {
      "default": 0,
      "type": "int",
      "desc": "1 = rename"
    }
  }
}
---
import { readdirSync, renameSync, existsSync, statSync } from "node:fs";
import { join } from "node:path";
const dir = {{folder|q}}, find = {{find|q}}, repl = {{replace|q}}, apply = {{apply}} === 1;
let n = 0;
for (const name of readdirSync(dir).sort()) {
  if (!statSync(join(dir, name)).isFile() || !name.includes(find)) continue;
  const to = name.split(find).join(repl);
  if (existsSync(join(dir, to))) { console.log(`SKIP (exists) ${name} -> ${to}`); continue; }
  console.log(`${apply ? "RENAMED" : "would rename"}: ${name} -> ${to}`);
  if (apply) renameSync(join(dir, name), join(dir, to));
  n++;
}
console.log(`${n} file(s) ${apply ? "renamed" : "to rename (dry run; set apply=1)"}`);
