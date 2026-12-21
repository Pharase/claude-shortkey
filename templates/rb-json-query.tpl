{
  "id": "rb-json-query",
  "lang": "ruby",
  "family": "json-query",
  "desc": "Ruby: read a JSON file and print the value at a dotted path (items.0.name, items.*.id)",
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
require "json"
def dig_path(node, parts)
  return node if parts.empty?
  head, *rest = parts
  return (node.is_a?(Hash) ? node.values : node).map { |x| dig_path(x, rest) } if head == "*"
  dig_path(node.is_a?(Array) ? node[Integer(head)] : node[head], rest)
end
data = JSON.parse(File.read({{path|q}}))
puts JSON.pretty_generate(dig_path(data, {{query|q}}.split(".").reject(&:empty?))) rescue puts dig_path(data, {{query|q}}.split(".").reject(&:empty?)).inspect
