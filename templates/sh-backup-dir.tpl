{
  "id": "sh-backup-dir",
  "lang": "bash",
  "family": "backup-dir",
  "desc": "Back up a folder to a timestamped .tar.gz and keep only the newest N backups",
  "tags": ["backup", "tar", "archive", "compress", "zip", "folder", "directory", "snapshot", "gzip"],
  "vars": {
    "src": {"default": "."},
    "dest": {"default": "./backups"},
    "keep": {"default": 5, "type": "int"}
  }
}
---
#!/usr/bin/env bash
set -euo pipefail
SRC={{src|sh}}
DEST={{dest|sh}}
KEEP={{keep}}

mkdir -p "$DEST"
NAME="$(basename "$(cd "$SRC" && pwd)")"
OUT="$DEST/${NAME}-$(date +%Y%m%d-%H%M%S).tar.gz"
DEST_ABS="$(cd "$DEST" && pwd)"
tar --exclude="$DEST_ABS" -czf "$OUT" -C "$(dirname "$(cd "$SRC" && pwd)")" "$NAME"
echo "created $OUT ($(du -h "$OUT" | cut -f1))"

ls -1t "$DEST"/"$NAME"-*.tar.gz 2>/dev/null | tail -n +$((KEEP + 1)) | while read -r old; do
  rm -f -- "$old" && echo "removed old $old"
done
