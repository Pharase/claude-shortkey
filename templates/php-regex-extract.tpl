{
  "id": "php-regex-extract",
  "lang": "php",
  "family": "regex-extract",
  "desc": "PHP: extract regex matches (default: emails) from a file with counts",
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
<?php
preg_match_all("/" . str_replace("/", "\\/", {{pattern|q}}) . "/u", file_get_contents({{path|q}}), $m);
$counts = array_count_values($m[0]);
arsort($counts);
echo count($m[0]) . " matches, " . count($counts) . " unique\n";
foreach (array_slice($counts, 0, {{limit}}, true) as $v => $n) printf("%5d  %s\n", $n, $v);
