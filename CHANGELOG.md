# Changelog

## 1.0.0 - 2026-11-30

First public release.

### Included
- `quick-worker` (Haiku), `standard-worker` (Sonnet) and `deep-reasoner` (Opus) subagents.
- `/smart-router` skill and a quality-first policy block for `CLAUDE.md`.
- Installers and uninstallers for Windows PowerShell and Bash, with backups.
- Install/uninstall tests and a validation script, run manually (no CI yet).

### Fixed compared with the unreleased draft
- The PowerShell installer and uninstaller crashed on an empty or missing `CLAUDE.md`.
- Uninstalling could delete a same-named agent the project had not installed.
- The Bash scripts needed Python.
- The policy text was duplicated and could differ between platforms.

### Tested on
- Windows 11: Windows PowerShell 5.1 and Git Bash.
- Not tested: macOS, Linux, PowerShell 7.

### Known limitations
- Routing is instruction-driven and not guaranteed. The parent session model does not change.
- Delegation can use more tokens than answering directly.
