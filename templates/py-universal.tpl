{
  "id": "py-universal",
  "lang": "python",
  "desc": "Python universal skeleton: imports, read/write helpers, main(args) with error handling; you write only the body",
  "tags": [
    "universal",
    "skeleton",
    "boilerplate",
    "main",
    "program",
    "starter",
    "generic",
    "python"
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
      "default": "print(\"args:\", len(args))",
      "desc": "the core logic; args = command-line arguments"
    }
  }
}
---
#!/usr/bin/env python3
# {{summary}}
import json
import os
import re
import sys
from pathlib import Path
{{imports}}


def read_text(path):
    return Path(path).read_text(encoding="utf-8")


def write_text(path, text):
    Path(path).write_text(text, encoding="utf-8")


{{helpers}}


def main(args):
    # BODY: write only the core logic here. In scope: args (list of str), read_text(path), write_text(path, text), json, os, re, sys, Path.
    # VARS: body (required), imports and helpers (optional). Everything else stays as is.
    # RETURNS: print results to stdout; errors are caught and exit with code 1.
    {{body|indent4}}


if __name__ == "__main__":
    try:
        main(sys.argv[1:])
    except Exception as e:
        print(f"error: {e}", file=sys.stderr)
        sys.exit(1)
