{
  "id": "php-json-query",
  "lang": "php",
  "family": "json-query",
  "desc": "PHP: read a JSON file and print the value at a dotted path (items.0.name, items.*.id)",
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
<?php
function get_path($node, array $parts) {
    if (!$parts) return $node;
    $h = array_shift($parts);
    if ($h === "*") return array_map(fn($x) => get_path($x, $parts), array_values($node));
    return get_path($node[$h], $parts);
}
$data = json_decode(file_get_contents({{path|q}}), true, 512, JSON_THROW_ON_ERROR);
$parts = array_values(array_filter(explode(".", {{query|q}}), "strlen"));
echo json_encode(get_path($data, $parts), JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE) . "\n";
