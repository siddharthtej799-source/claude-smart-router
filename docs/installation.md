# Installer details

Both installers work in this order:

1. Check `CLAUDE.md` (UTF-16 or broken markers stop the run) and check for same-named files this project did not install. Nothing is written if a check fails.
2. Copy the three agents and the skill, backing up any file whose content would change.
3. Back up `CLAUDE.md` if it exists and would change, then replace or append the block from `policy.md`.

Existing content in `CLAUDE.md` is preserved, including its line endings and a UTF-8 byte order mark. One exception: if the file did not end with a newline, one is added, and it stays after uninstalling.

If the installer created `CLAUDE.md`, uninstalling leaves it behind as an empty file.

The installers are not atomic. If one is interrupted, run it again.

To share the router with a team, copy `.claude/agents/` and `.claude/skills/` into your repository's `.claude/` folder and commit them. The global policy block is not shared that way.
