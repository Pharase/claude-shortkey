{
  "id": "py-json-query",
  "lang": "python",
  "family": "json-query",
  "desc": "Read a JSON file and print the value at a dotted path (e.g. items.0.name, items.*.id)",
  "tags": ["json", "query", "read", "parse", "path", "extract", "jq", "file", "value"],
  "vars": {
    "path": {"default": "data.json"},
    "query": {"default": "", "desc": "dotted path; '*' maps over a list; empty = whole doc"}
  }
}
---
import json

PATH = {{path|q}}
QUERY = {{query|q}}


def get(node, parts):
    if not parts:
        return node
    head, rest = parts[0], parts[1:]
    if head == "*":
        items = node.values() if isinstance(node, dict) else node
        return [get(x, rest) for x in items]
    if isinstance(node, list):
        return get(node[int(head)], rest)
    return get(node[head], rest)


with open(PATH, encoding="utf-8") as f:
    data = json.load(f)
result = get(data, [p for p in QUERY.split(".") if p])
print(json.dumps(result, indent=2, ensure_ascii=False)[:5000])
