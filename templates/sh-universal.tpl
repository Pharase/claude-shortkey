{
  "id": "sh-universal",
  "lang": "bash",
  "desc": "Bash universal skeleton: strict mode, die/read helpers, main \"$@\"; you write only the body",
  "tags": [
    "universal",
    "skeleton",
    "boilerplate",
    "main",
    "program",
    "starter",
    "generic",
    "bash"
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
      "default": "echo \"args: $#\"",
      "desc": "the core logic; args = command-line arguments"
    }
  }
}
---
#!/usr/bin/env bash
# {{summary}}
set -euo pipefail
{{imports}}

die() { echo "error: $*" >&2; exit 1; }
read_text() { cat -- "$1"; }

{{helpers}}

main() {
  # BODY: write only the core logic here. In scope: "$@" / $1.. (arguments), die MESSAGE, read_text FILE; strict mode is on.
  # VARS: body (required), imports and helpers (optional). Everything else stays as is.
  # RETURNS: print results to stdout; errors are caught and exit with code 1.
  {{body|indent2}}
}

main "$@"
