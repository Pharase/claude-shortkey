{
  "id": "php-word-freq",
  "lang": "php",
  "family": "word-freq",
  "desc": "PHP: word frequency and text stats for a file",
  "tags": [
    "word",
    "frequency",
    "count",
    "text",
    "statistics",
    "words",
    "top"
  ],
  "vars": {
    "path": {
      "default": "input.txt"
    },
    "top": {
      "default": 20,
      "type": "int"
    },
    "min_len": {
      "default": 3,
      "type": "int"
    }
  }
}
---
<?php
$text = file_get_contents({{path|q}});
preg_match_all('/\p{L}+/u', mb_strtolower($text), $m);
$words = $m[0];
$counts = array_count_values(array_filter($words, fn($w) => mb_strlen($w) >= {{min_len}}));
arsort($counts);
printf("chars=%d words=%d unique=%d\n", mb_strlen($text), count($words), count(array_unique($words)));
foreach (array_slice($counts, 0, {{top}}, true) as $w => $n) printf("%6d  %s\n", $n, $w);
