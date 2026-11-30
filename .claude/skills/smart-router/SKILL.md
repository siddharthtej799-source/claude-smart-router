---
name: smart-router
description: Assess a task's complexity and risk, then recommend or delegate to the appropriate Haiku, Sonnet, or Opus specialist. Use when the user invokes /smart-router or asks for intelligent model routing.
---

# Smart Router

Assess the user's task before doing substantial work. This is a quality-first, instruction-driven routing policy; it is not a guaranteed classifier.

## Routing policy

- **Haiku (`quick-worker`)**: only short, simple, low-risk work: concise rewriting, formatting, simple extraction, small summaries, or similarly bounded tasks.
- **Sonnet (`standard-worker`)**: default for most coding, feature work, ordinary debugging, tests, research synthesis, design/business planning, and normal multi-step tasks.
- **Opus (`deep-reasoner`)**: reserve for genuinely difficult architecture, difficult multi-layer debugging, security-sensitive analysis, major risky refactors, or complex high-consequence trade-offs.
- If uncertain, choose Sonnet.
- Do not choose Opus merely because a prompt is long.
- Do not spawn a subagent for trivial tasks; delegation adds overhead and may consume additional usage.

## Execution

1. Briefly classify the task by complexity and risk.
2. If delegation would materially help, invoke exactly one matching specialist agent.
3. Give that agent a focused task, relevant context, constraints, and expected output.
4. Review the returned work before presenting it. Validate code or claims where practical.
5. If delegation is unnecessary, handle the task directly using the current session model and say so only when useful.

The parent session does not automatically change models. The specialist agent uses the model configured in its own agent definition. Claude Code decides whether and how to delegate; this skill cannot force routing or intercept every prompt.

<!-- claude-smart-router -->
