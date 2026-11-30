#!/usr/bin/env bash
# Usage: ./install.sh [--force]
# Installs into $CLAUDE_CONFIG_DIR, or ~/.claude when it is not set.
set -euo pipefail
export LC_ALL=C

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
. "$ROOT/lib.sh"

FORCE=0
case "${1:-}" in
  "") ;;
  --force) FORCE=1 ;;
  *) die "unknown option: $1 (only --force is supported)" ;;
esac

# Check everything before changing anything.
check_claude_md
for rel in "${FILES[@]}"; do
  dest="$CLAUDE_DIR/$rel"
  if [[ -e "$dest" && $FORCE -eq 0 ]] && ! owned "$dest" && ! cmp -s "$ROOT/.claude/$rel" "$dest"; then
    die "$dest exists and was not installed by this project. Nothing was changed. Re-run with --force to back it up and replace it."
  fi
done

for rel in "${FILES[@]}"; do
  dest="$CLAUDE_DIR/$rel"
  mkdir -p "$(dirname "$dest")"
  if [[ -f "$dest" ]] && ! cmp -s "$ROOT/.claude/$rel" "$dest"; then backup "$rel"; fi
  cp "$ROOT/.claude/$rel" "$dest"
done

new="$(mktemp)"
trap 'rm -f "$new"' EXIT
eol=$'\n'
if [[ -f "$CLAUDE_MD" ]]; then
  if grep -q $'\r' "$CLAUDE_MD"; then eol=$'\r\n'; fi
  strip_block >"$new"
  if [[ -s "$new" ]]; then
    if [[ -n "$(tail -c1 "$new")" ]]; then printf '%s' "$eol" >>"$new"; fi
    printf '%s' "$eol" >>"$new"
  fi
fi
while IFS= read -r line || [[ -n "$line" ]]; do
  printf '%s%s' "${line%$'\r'}" "$eol" >>"$new"
done <"$ROOT/policy.md"
if ! cmp -s "$new" "$CLAUDE_MD"; then
  if [[ -f "$CLAUDE_MD" ]]; then backup CLAUDE.md; fi
  cat "$new" >"$CLAUDE_MD" # cat, not mv: keeps symlinks and permissions
fi

echo "Claude Smart Router installed in $CLAUDE_DIR"
if [[ -n "$BACKUP_DIR" ]]; then echo "Backups: $BACKUP_DIR"; fi
echo "Start a new Claude Code session, then try: /smart-router <your task>"
