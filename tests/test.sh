#!/usr/bin/env bash
# Install/uninstall tests. Everything happens in a temporary directory.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
n=0
fail() {
  echo "FAIL: $*" >&2
  exit 1
}
fresh() {
  n=$((n + 1))
  export CLAUDE_CONFIG_DIR="$TMP/case $n"
  mkdir -p "$CLAUDE_CONFIG_DIR"
  M="$CLAUDE_CONFIG_DIR/CLAUDE.md"
}
inst() { bash "$ROOT/install.sh" "$@" >/dev/null 2>&1; }
uninst() { bash "$ROOT/uninstall.sh" >/dev/null 2>&1; }
blocks() { grep -c 'BEGIN CLAUDE-SMART-ROUTER' "$M" || true; }

fresh
inst || fail "fresh install"
for f in agents/quick-worker.md agents/standard-worker.md agents/deep-reasoner.md skills/smart-router/SKILL.md; do
  cmp -s "$ROOT/.claude/$f" "$CLAUDE_CONFIG_DIR/$f" || fail "$f not installed"
done
[[ $(blocks) == 1 ]] || fail "policy block missing"
[[ ! -e "$CLAUDE_CONFIG_DIR/backups" ]] || fail "fresh install made a backup"
inst || fail "reinstall"
[[ $(blocks) == 1 ]] || fail "reinstall duplicated the block"
[[ ! -e "$CLAUDE_CONFIG_DIR/backups" ]] || fail "no-op reinstall made a backup"
uninst || fail "uninstall"
[[ ! -e "$CLAUDE_CONFIG_DIR/agents/quick-worker.md" && ! -e "$CLAUDE_CONFIG_DIR/skills/smart-router" ]] || fail "files left behind"
[[ $(blocks) == 0 ]] || fail "block left behind"

fresh
: >"$M"
inst || fail "install with empty CLAUDE.md"
uninst || fail "uninstall back to empty"
[[ -f "$M" && ! -s "$M" ]] || fail "empty CLAUDE.md not restored"

# User content must survive byte for byte: LF, CRLF and a UTF-8 BOM with non-ASCII text.
for content in '# Mine\n\nKeep me.\n' '# Mine\r\n\r\nKeep me.\r\n' '\357\273\277# Caf\303\251 \342\200\224 notes\n'; do
  fresh
  printf '%b' "$content" >"$M"
  cp "$M" "$TMP/orig"
  inst || fail "install over user content"
  inst || fail "reinstall over user content"
  [[ $(blocks) == 1 ]] || fail "block count over user content"
  cmp -s "$(find "$CLAUDE_CONFIG_DIR/backups" -name CLAUDE.md | head -1)" "$TMP/orig" || fail "original not backed up"
  uninst || fail "uninstall over user content"
  cmp -s "$M" "$TMP/orig" || fail "user content changed: $content"
done

# Content added after the block stays.
fresh
inst
printf 'added later\n' >>"$M"
uninst
[[ "$(cat "$M")" == "added later" ]] || fail "content after the block was lost"

# Someone else's agent with the same name.
fresh
mkdir -p "$CLAUDE_CONFIG_DIR/agents"
Q="$CLAUDE_CONFIG_DIR/agents/quick-worker.md"
echo mine >"$Q"
if inst; then fail "overwrote a foreign agent without --force"; fi
[[ "$(cat "$Q")" == mine && ! -e "$M" && ! -e "$CLAUDE_CONFIG_DIR/skills" ]] || fail "refused install still changed things"
uninst || fail "uninstall with foreign agent"
[[ "$(cat "$Q")" == mine ]] || fail "uninstall removed a foreign agent"
inst --force || fail "forced install"
grep -rqx mine "$CLAUDE_CONFIG_DIR/backups" || fail "forced install did not back up"

# Broken markers: change nothing.
fresh
printf 'a\n<!-- BEGIN CLAUDE-SMART-ROUTER -->\nb\n' >"$M"
cp "$M" "$TMP/orig"
if inst; then fail "installed over broken markers"; fi
if uninst; then fail "uninstalled over broken markers"; fi
cmp -s "$M" "$TMP/orig" || fail "broken markers: CLAUDE.md changed"
[[ ! -e "$CLAUDE_CONFIG_DIR/agents" ]] || fail "broken markers: files installed"

fresh
uninst || fail "uninstall with nothing installed"
[[ -z "$(ls -A "$CLAUDE_CONFIG_DIR")" ]] || fail "uninstall created files"

echo "All shell tests passed."
