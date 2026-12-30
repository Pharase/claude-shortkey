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
SRC_ABS="$(cd "$SRC" && pwd)"
NAME="$(basename "$SRC_ABS")"
PARENT="$(dirname "$SRC_ABS")"
DEST_ABS="$(cd "$DEST" && pwd)"
OUT="$DEST_ABS/${NAME}-$(date +%Y%m%d-%H%M%S).tar.gz"
# tar matches --exclude against member names (relative to PARENT), so exclude DEST by that name
case "$DEST_ABS/" in
  "$SRC_ABS"/*) EXCLUDE=(--exclude="${DEST_ABS#"$PARENT"/}") ;;
  *) EXCLUDE=() ;;
esac
tar ${EXCLUDE[@]+"${EXCLUDE[@]}"} -czf "$OUT" -C "$PARENT" "$NAME"
echo "created $OUT ($(du -h "$OUT" | cut -f1))"

# only this folder's own backups: "app" must not match "app-data-..."
ls -1t "$DEST"/"$NAME"-[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9].tar.gz 2>/dev/null | tail -n +$((KEEP + 1)) | while read -r old; do
  rm -f -- "$old" && echo "removed old $old"
done
