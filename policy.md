<!-- BEGIN CLAUDE-SMART-ROUTER -->
## Claude Smart Router - quality-first delegation

For substantial tasks, assess complexity and risk and consider delegating to one specialist:
- `quick-worker` (Haiku): only short, simple, low-risk tasks.
- `standard-worker` (Sonnet): default for most coding and ordinary multi-step work.
- `deep-reasoner` (Opus): genuinely complex architecture, difficult debugging, security-sensitive work, major risky refactors, or high-consequence trade-offs.

If uncertain, choose Sonnet. Do not delegate trivial tasks. Review delegated work before presenting it. This is instruction-driven guidance, not guaranteed automatic routing; the parent session model does not change automatically. The user can explicitly invoke `/smart-router`.
<!-- END CLAUDE-SMART-ROUTER -->
