# Contributing

Issues and pull requests are welcome.

1. Fork the repository and create a branch.
2. Keep changes small. No new dependencies, API keys or network calls.
3. Keep the Bash and PowerShell installers behaving the same, and add a case to both test scripts when behaviour changes.
4. Run the tests (see [Testing](README.md#testing)).
5. Do not claim support for a platform you have not tested, and do not describe routing as guaranteed or automatic.

Installers must never touch a real configuration in tests. Use a temporary `CLAUDE_CONFIG_DIR` or `-ClaudeDir`.

Every installed agent and skill file must keep the `<!-- claude-smart-router -->` line, or the uninstaller will leave it behind.
