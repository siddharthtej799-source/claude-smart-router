# Claude Smart Router

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Quality-first model routing for [Claude Code](https://code.claude.com/docs): three specialist subagents, one skill and a short global policy that tell Claude **when** to delegate to Haiku, Sonnet or Opus.

> **What this is not:** automatic model switching. Routing is instruction-driven delegation. Claude decides whether to delegate, and your parent session model never changes by itself.
>
> This is a community project, not an Anthropic product.

## Get it

- **Basic (free):** this repository. Install with `install.ps1` (Windows) or `install.sh` (macOS/Linux, untested). You can also get it as a ready-to-use skill on Agensi (free, needs a free account): https://www.agensi.io/r/C8665935
- **Pro ($9 one-time):** 7 specialist helpers (code reviewer, test writer, debugger, docs writer and more), cost-saver and max-quality modes, task presets, brief templates and a troubleshooting guide. New to Agensi? Sign up with https://www.agensi.io/r/C8665935 first, then open the [Pro page](https://agensi.io/skills/smart-router-pro-7-specialist-agents-and-cost-modes-for-claude-code).
- **No account? Direct download of Basic:** https://drive.google.com/file/d/1r8S5KnfPCmzIV81TrmaUTkophnbawpgo/view?usp=drivesdk

| | Basic | Pro |
| --- | --- | --- |
| Specialist helpers | 3 | 7 |
| Modes (balanced, cost-saver, max-quality) | no | yes |
| Task presets and brief templates | no | yes |
| Price | free | $9 |

_The Agensi links above are affiliate links. They cost you nothing extra and help support this project._

## Features

- `quick-worker` (Haiku) for short, simple, low-risk tasks.
- `standard-worker` (Sonnet), the default for most coding and multi-step work.
- `deep-reasoner` (Opus) for complex architecture, difficult debugging and high-risk work.
- `/smart-router` skill to apply the policy to a specific task.
- Installers for Windows (PowerShell) and macOS/Linux (Bash, not yet tested on those systems) that back up files before changing them.
- Uninstallers that remove only what this project installed.
- No API keys, no network calls, no hooks, no changes to `settings.json`.

## How routing works

1. You send a request to your normal (parent) session.
2. The policy block in `~/.claude/CLAUDE.md`, or the `/smart-router` skill, asks Claude to judge complexity and risk.
3. If delegation helps, Claude calls one subagent. Its frontmatter sets the model.
4. The subagent returns its result, and the parent session reviews it before answering.

If Claude is unsure, the policy says to pick Sonnet. Trivial tasks should not be delegated at all.

## Architecture

```mermaid
flowchart TD
    U[Your request] --> P[Parent session<br/>model: whatever you selected]
    C[CLAUDE.md policy block] -. guides .-> P
    S["/smart-router skill"] -. guides .-> P
    P -->|trivial| A[Answer directly]
    P -->|simple, low-risk| H[quick-worker<br/>Haiku]
    P -->|default| M[standard-worker<br/>Sonnet]
    P -->|complex or high-risk| O[deep-reasoner<br/>Opus]
    H --> R[Parent reviews the result]
    M --> R
    O --> R
```

## Requirements

- Claude Code (CLI, or the Code tab of the Claude desktop app). The regular Chat tab is not supported.
- An account with access to the models you configure. Usage is billed or counted as normal.
- Windows: PowerShell 5.1 or newer. macOS/Linux: Bash, `awk` and standard core utilities.

## Installation

Download the repository:

```bash
git clone https://github.com/siddharthtej799-source/claude-smart-router.git
cd claude-smart-router
```

Or use **Code → Download ZIP** on GitHub and extract it.

### Windows (PowerShell)

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

### macOS and Linux

Not yet tested on either system. Reports are welcome.

```bash
bash install.sh
```

Then start a **new** Claude Code session. We suggest Sonnet as the parent model:

```text
/model sonnet
```

### What the installer changes

| Path (under `~/.claude`) | Change |
| --- | --- |
| `agents/quick-worker.md` | created |
| `agents/standard-worker.md` | created |
| `agents/deep-reasoner.md` | created |
| `skills/smart-router/SKILL.md` | created |
| `CLAUDE.md` | one marked block appended; the rest is preserved |

- If `CLAUDE_CONFIG_DIR` is set, the installers use it instead of `~/.claude`. PowerShell also accepts `-ClaudeDir <path>`.
- Files that would change are first copied to `~/.claude/backups/claude-smart-router-<time>-<id>/`.
- If an agent or skill with the same name exists and was not installed by this project, the installer stops without changing anything. `-Force` (PowerShell) or `--force` (Bash) backs it up and replaces it.
- Running the installer again is safe. It does not duplicate the block.

### Uninstall

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
```

```bash
bash uninstall.sh
```

Only files containing the `<!-- claude-smart-router -->` marker and the marked `CLAUDE.md` block are removed, after a backup. Backups are kept.

## Usage

Describe your task normally, or ask for routing explicitly:

```text
/smart-router Rewrite this error message so a customer can understand it: ...
/smart-router Fix this React component's responsive layout and add a test.
/smart-router Review this login flow for security risks before we ship it.
```

| Task | Expected route |
| --- | --- |
| Rewrite one sentence | answered directly, or `quick-worker` |
| Ordinary bug fix or feature | Sonnet: directly, or `standard-worker` |
| Security review, risky refactor | `deep-reasoner` |

These are expectations, not guarantees. Check the transcript to see which agent actually ran.

## Screenshots

*Placeholders. Screenshots have not been captured yet.*

| View | Image |
| --- | --- |
| `/smart-router` delegating to `deep-reasoner` | _to be added_ |
| The three agents available in a session | _to be added_ |

## Configuration

**Models.** Each file in `.claude/agents/` has a `model` field. The defaults are the aliases `haiku`, `sonnet` and `opus`. You can use a full model ID or `inherit` instead. Aliases can resolve to different versions on different providers.

Things that can override an agent's model:

- `CLAUDE_CODE_SUBAGENT_MODEL` together with `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` takes priority over the `model` field.
- An organisation's `availableModels` restriction can make an agent fall back to another model.

See the [subagent documentation](https://code.claude.com/docs/en/sub-agents).

**Policy.** Edit `policy.md` (the global block) and `.claude/skills/smart-router/SKILL.md`, then run the installer again. Edit the files in this repository rather than the installed copies: reinstalling replaces installed copies (after backing them up).

**Skill only.** To use `/smart-router` without the global policy, install and then delete the block between the `BEGIN` and `END` markers in `CLAUDE.md`. Reinstalling adds it back.

## Troubleshooting

| Problem | Try this |
| --- | --- |
| `/smart-router` or the agents are missing | Start a new session. Check the files in `~/.claude/agents/` and `~/.claude/skills/smart-router/`. |
| `/agents` does not list anything | Newer Claude Code versions only print a reminder. Ask Claude "which subagents can you use?" |
| Claude answers directly | Expected for small tasks. Use `/smart-router` to ask explicitly. |
| Installer says a file "was not installed by this project" | You have your own file with that name, or a copy from an unreleased earlier version. Compare, then use `--force` / `-Force`. |
| "unmatched or repeated router markers" | Fix the `BEGIN`/`END` comment lines in `CLAUDE.md` so there is exactly one pair, or none. |
| "is UTF-16" | Save `CLAUDE.md` as UTF-8. |
| PowerShell blocks the script | Use the `-ExecutionPolicy Bypass -File` form shown above. |
| A model is unavailable | Change the `model` field to one your account can use. |

## Limitations

- Routing is not deterministic. There is no classifier or proxy intercepting prompts.
- The parent session model does not change.
- Subagents start without your conversation context. Delegation can use **more** tokens and time than answering directly, especially `standard-worker` when your parent session is already Sonnet.
- The policy is global: it applies to every project on your account.
- Agent names are global too. A project-level agent with the same name takes priority.

## FAQ

**Does this save money?** Not necessarily. It aims at quality first.

**Does it work in the Claude Desktop Chat tab or other AI tools?** No.

**Does it send data anywhere?** The scripts make no network calls. Claude Code itself behaves as usual.

**Why not make Haiku the default?** Quality first: when in doubt, Sonnet.

**Can I check that the HTML markers are not confusing Claude?** Claude Code strips block-level HTML comments from `CLAUDE.md` before the model reads it ([memory docs](https://code.claude.com/docs/en/memory)).

## Testing

```bash
python tests/validate.py
bash tests/test.sh
```

```powershell
powershell -ExecutionPolicy Bypass -File .\tests\test.ps1
```

The tests use temporary directories and never touch your real `~/.claude`. **Tested so far:** Windows 11 with Windows PowerShell 5.1 and Git Bash. **Not yet tested:** macOS, Linux and PowerShell 7. There is no automated CI. The tests check installation, not how Claude chooses to route.

## Project layout

```text
claude-smart-router/
├── .claude/
│   ├── agents/            quick-worker, standard-worker, deep-reasoner
│   └── skills/smart-router/SKILL.md
├── .github/               issue and pull request templates
├── docs/                  installer details, troubleshooting
├── tests/                 validate.py, test.sh, test.ps1
├── policy.md              the block added to CLAUDE.md
├── install.sh / install.ps1
├── uninstall.sh / uninstall.ps1
├── lib.sh / lib.ps1       shared installer functions
├── CHANGELOG.md
├── CONTRIBUTING.md
└── LICENSE
```

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
