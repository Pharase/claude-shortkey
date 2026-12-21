{
  "id": "ts-json-query",
  "lang": "typescript",
  "family": "json-query",
  "desc": "TypeScript: read a JSON file and print the value at a dotted path (items.0.name, items.*.id)",
  "tags": [
    "json",
    "query",
    "read",
    "parse",
    "path",
    "extract",
    "jq",
    "value"
  ],
  "vars": {
    "path": {
      "default": "data.json"
    },
    "query": {
      "default": "items.0.name"
    }
  }
}
---
import { readFileSync } from "node:fs";
const get = (node: any, parts: string[]): any => {
  if (!parts.length) return node;
  const [h, ...rest] = parts;
  if (h === "*") return Object.values(node).map((x) => get(x, rest));
  return get(node[Array.isArray(node) ? Number(h) : h], rest);
};
const data = JSON.parse(readFileSync({{path|q}}, "utf8"));
console.log(JSON.stringify(get(data, ({{query|q}} as string).split(".").filter(Boolean)), null, 2));
