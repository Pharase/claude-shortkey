{
  "id": "php-universal",
  "lang": "php",
  "desc": "PHP universal skeleton: strict types, read/write helpers, main(array $args) with error handling",
  "tags": [
    "universal",
    "skeleton",
    "boilerplate",
    "main",
    "program",
    "starter",
    "generic",
    "php"
  ],
  "family": "universal",
  "universal": true,
  "vars": {
    "summary": {
      "default": "Universal program",
      "desc": "one line, shown as a comment"
    },
    "imports": {
      "default": "",
      "desc": "extra imports/includes, one per line"
    },
    "helpers": {
      "default": "",
      "desc": "extra functions or types"
    },
    "body": {
      "default": "echo \"args: \" . count($args) . \"\\n\";",
      "desc": "the core logic; args = command-line arguments"
    }
  }
}
---
<?php
// {{summary}}
declare(strict_types=1);
{{imports}}

function read_text(string $path): string { return (string)file_get_contents($path); }
function write_text(string $path, string $text): void { file_put_contents($path, $text); }

{{helpers}}

function main(array $args): void
{
    {{body|indent4}}
}

try {
    main(array_slice($argv, 1));
} catch (Throwable $e) {
    fwrite(STDERR, "error: " . $e->getMessage() . "\n");
    exit(1);
}
