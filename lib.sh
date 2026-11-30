# shellcheck shell=bash
# shellcheck disable=SC2034
# Shared by install.sh and uninstall.sh.
CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
CLAUDE_MD="$CLAUDE_DIR/CLAUDE.md"
BEGIN_MARK="<!-- BEGIN CLAUDE-SMART-ROUTER -->"
END_MARK="<!-- END CLAUDE-SMART-ROUTER -->"
OWNER_MARK="<!-- claude-smart-router -->"
BACKUP_DIR=""
FILES=(agents/quick-worker.md agents/standard-worker.md agents/deep-reasoner.md skills/smart-router/SKILL.md)

die() {
  echo "Error: $*" >&2
  exit 1
}

owned() { grep -qF -- "$OWNER_MARK" "$1"; }

backup() {
  if [[ -z "$BACKUP_DIR" ]]; then
    mkdir -p "$CLAUDE_DIR/backups"
    BACKUP_DIR="$(mktemp -d "$CLAUDE_DIR/backups/claude-smart-router-$(date +%Y%m%d-%H%M%S)-XXXXXX")"
  fi
  mkdir -p "$BACKUP_DIR/$(dirname "$1")"
  cp -p "$CLAUDE_DIR/$1" "$BACKUP_DIR/$1"
}

# Refuse to edit a CLAUDE.md we could damage.
check_claude_md() {
  if [[ ! -f "$CLAUDE_MD" ]]; then return 0; fi
  case "$(head -c2 "$CLAUDE_MD" | od -An -tx1 | tr -d ' \n')" in
    fffe | feff) die "$CLAUDE_MD is UTF-16. Save it as UTF-8 first. Nothing was changed." ;;
  esac
  awk -v BINMODE=3 -v b="$BEGIN_MARK" -v e="$END_MARK" '
    { l = $0; sub(/\r$/, "", l); if (NR == 1) sub(/^\357\273\277/, "", l) }
    l == b { if (seen) bad = 1; open = 1; seen = 1 }
    l == e { if (!open) bad = 1; open = 0 }
    END { exit (bad || open) }
  ' "$CLAUDE_MD" || die "$CLAUDE_MD has unmatched or repeated router markers. Fix them by hand. Nothing was changed."
}

has_block() {
  [[ -f "$CLAUDE_MD" ]] && awk -v BINMODE=3 -v b="$BEGIN_MARK" '
    { l = $0; sub(/\r$/, "", l); if (NR == 1) sub(/^\357\273\277/, "", l) }
    l == b { found = 1 }
    END { exit !found }
  ' "$CLAUDE_MD"
}

# BINMODE=3 stops Git Bash awk from dropping carriage returns.
# Print CLAUDE.md without our block (and the blank line we added before it).
strip_block() {
  if ! has_block; then
    cat "$CLAUDE_MD"
    return
  fi
  awk -v BINMODE=3 -v b="$BEGIN_MARK" -v e="$END_MARK" '
    { l = $0; sub(/\r$/, "", l); if (NR == 1) sub(/^\357\273\277/, "", l) }
    l == b { skip = 1; held = 0; next }
    skip { if (l == e) skip = 0; next }
    held { print blank; held = 0 }
    l == "" { held = 1; blank = $0; next }
    { print }
    END { if (held) print blank }
  ' "$CLAUDE_MD"
}
