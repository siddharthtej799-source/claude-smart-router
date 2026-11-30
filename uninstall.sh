#!/usr/bin/env bash
# Removes only files carrying this project's marker, and the marked CLAUDE.md block.
set -euo pipefail
export LC_ALL=C

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
. "$ROOT/lib.sh"

check_claude_md

for rel in "${FILES[@]}"; do
  dest="$CLAUDE_DIR/$rel"
  if [[ ! -f "$dest" ]]; then continue; fi
  if owned "$dest"; then
    backup "$rel"
    rm -f "$dest"
  else
    echo "Kept $dest (not installed by this project)."
  fi
done
rmdir "$CLAUDE_DIR/skills/smart-router" 2>/dev/null || true

if has_block; then
  backup CLAUDE.md
  new="$(mktemp)"
  trap 'rm -f "$new"' EXIT
  strip_block >"$new"
  cat "$new" >"$CLAUDE_MD"
fi

echo "Claude Smart Router removed from $CLAUDE_DIR"
if [[ -n "$BACKUP_DIR" ]]; then echo "Backups: $BACKUP_DIR"; fi
