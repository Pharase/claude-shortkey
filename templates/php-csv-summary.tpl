{
  "id": "php-csv-summary",
  "lang": "php",
  "family": "csv-summary",
  "desc": "PHP: summarize a CSV file (rows, columns, numeric stats)",
  "tags": [
    "csv",
    "summary",
    "stats",
    "describe",
    "table",
    "data",
    "columns",
    "analyze"
  ],
  "vars": {
    "path": {
      "default": "data.csv"
    },
    "delimiter": {
      "default": ","
    }
  }
}
---
<?php
$f = fopen({{path|q}}, "r");
$head = fgetcsv($f, null, {{delimiter|q}}, '"', "");
$rows = [];
while (($r = fgetcsv($f, null, {{delimiter|q}}, '"', "")) !== false) if ($r !== [null]) $rows[] = $r;
echo "rows: " . count($rows) . "\ncolumns (" . count($head) . "): " . implode(", ", $head) . "\n";
foreach ($head as $i => $c) {
    $vals = array_values(array_filter(array_column($rows, $i), fn($v) => $v !== "" && $v !== null));
    if ($vals && count(array_filter($vals, "is_numeric")) === count($vals)) {
        printf("  %s: numeric min=%g max=%g mean=%.4g\n", $c, min($vals), max($vals), array_sum($vals) / count($vals));
    } else {
        printf("  %s: text unique=%d\n", $c, count(array_unique($vals)));
    }
}
