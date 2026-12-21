{
  "id": "php-batch-rename",
  "lang": "php",
  "family": "batch-rename",
  "desc": "PHP: batch rename files in a folder by text find/replace (dry run by default)",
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
<?php
[$dir, $find, $repl, $apply] = [{{folder|q}}, {{find|q}}, {{replace|q}}, {{apply}} === 1];
$n = 0;
$names = scandir($dir);
foreach ($names as $name) {
    if (!is_file("$dir/$name") || !str_contains($name, $find)) continue;
    $to = str_replace($find, $repl, $name);
    if (file_exists("$dir/$to")) { echo "SKIP (exists) $name -> $to\n"; continue; }
    echo ($apply ? "RENAMED" : "would rename") . ": $name -> $to\n";
    if ($apply) rename("$dir/$name", "$dir/$to");
    $n++;
}
echo "$n file(s) " . ($apply ? "renamed" : "to rename (dry run; set apply=1)") . "\n";
