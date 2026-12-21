{
  "id": "php-grep-lines",
  "lang": "php",
  "family": "grep-lines",
  "desc": "PHP: print lines of a file matching a regex with line numbers",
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
<?php
$re = "/" . str_replace("/", "\\/", {{pattern|q}}) . "/" . ({{ignore_case}} ? "i" : "");
$lines = file({{path|q}}, FILE_IGNORE_NEW_LINES);
$hits = array_filter($lines, fn($l) => preg_match($re, $l));
echo count($hits) . " matching lines of " . count($lines) . "\n";
foreach (array_slice($hits, 0, {{limit}}, true) as $i => $l) printf("%6d: %s\n", $i + 1, $l);
