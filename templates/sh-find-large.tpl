{
  "id": "sh-find-large",
  "lang": "bash",
  "family": "find-large-files",
  "desc": "Shell: list the largest files under a folder above a size (disk usage cleanup)",
  "tags": ["find", "large", "files", "disk", "usage", "size", "space", "cleanup", "du", "shell"],
  "vars": {
    "dir": {"default": "."},
    "min_size": {"default": "1M", "desc": "find -size format: 500k, 10M, 1G"},
    "limit": {"default": 20, "type": "int"}
  }
}
---
#!/usr/bin/env bash
set -uo pipefail
DIR={{dir|sh}}
MIN={{min_size|sh}}
LIMIT={{limit}}

echo "files >= $MIN under $DIR:"
find "$DIR" -type f -size +"$MIN" -print0 2>/dev/null \
  | xargs -0 -r du -h 2>/dev/null \
  | sort -rh | head -n "$LIMIT"
echo "total in $DIR: $(du -sh "$DIR" 2>/dev/null | cut -f1)"
