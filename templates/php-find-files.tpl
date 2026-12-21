{
  "id": "php-find-files",
  "lang": "php",
  "family": "find-files",
  "desc": "PHP: find files by extension and minimum size, largest first",
  "tags": [
    "find",
    "files",
    "search",
    "size",
    "large",
    "walk",
    "directory",
    "folder",
    "list"
  ],
  "vars": {
    "root": {
      "default": "."
    },
    "ext": {
      "default": "",
      "desc": "e.g. log; empty = all"
    },
    "min_kb": {
      "default": 0,
      "type": "int"
    },
    "limit": {
      "default": 20,
      "type": "int"
    }
  }
}
---
<?php
$hits = [];
$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator({{root|q}}, FilesystemIterator::SKIP_DOTS));
foreach ($it as $f) {
    if (!$f->isFile() || ({{ext|q}} !== "" && $f->getExtension() !== ltrim({{ext|q}}, "."))) continue;
    if ($f->getSize() >= {{min_kb}} * 1024) $hits[] = [$f->getSize(), $f->getPathname()];
}
rsort($hits);
echo count($hits) . " files\n";
foreach (array_slice($hits, 0, {{limit}}) as [$s, $p]) printf("%10.1f KB  %s\n", $s / 1024, $p);
