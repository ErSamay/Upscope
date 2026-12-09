# Agent Hooks

Shared guardrail hook used by every AI tool in this repo.

| File | Purpose |
|---|---|
| `guard.py` | Checks every tool call. Answers allow, ask or deny in each tool's format |
| `test_guard.py` | Tests for every rule and every tool format |

Usage from a tool's hook config:

```bash
python3 scripts/agent-hooks/guard.py <claude|codex|cursor|gemini|antigravity>
```

Run the tests after any change:

```bash
python3 scripts/agent-hooks/test_guard.py
```

Rules are listed in `AGENTS.md` (Guardrails). Wiring per tool is in `docs/ai-tools.md`.
