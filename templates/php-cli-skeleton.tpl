{
  "id": "php-cli-skeleton",
  "lang": "php",
  "family": "cli-skeleton",
  "desc": "PHP: command-line script skeleton with getopt (--output, --verbose, --help)",
  "tags": [
    "cli",
    "command",
    "line",
    "getopt",
    "args",
    "arguments",
    "skeleton",
    "boilerplate"
  ],
  "run_args": [
    "--help"
  ],
  "vars": {
    "name": {
      "default": "mytool"
    },
    "description": {
      "default": "Process an input file."
    }
  }
}
---
<?php
$opts = getopt("o:vh", ["output:", "verbose", "help"], $rest);
$args = array_slice($argv, $rest);
if (isset($opts["h"]) || isset($opts["help"]) || !$args) {
    echo "usage: " . {{name|q}} . " [-o output] [-v] INPUT\n" . {{description|q}} . "\n";
    exit(0);
}
$out = $opts["o"] ?? $opts["output"] ?? null;
$result = file_get_contents($args[0]); // TODO: transform
if ($out) { file_put_contents($out, $result); if (isset($opts["v"]) || isset($opts["verbose"])) fwrite(STDERR, "wrote $out\n"); }
else echo $result;
