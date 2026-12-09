# AI Tools Setup

How each AI coding tool picks up the shared rules and hooks in this repo.

## Rules

`AGENTS.md` is the single source of truth. Do not create `GEMINI.md`,
`.cursorrules` or other rule files, because they can override or conflict with it.

| Tool | Reads rules from | How |
|---|---|---|
| Claude Code | `CLAUDE.md` | Imports `AGENTS.md` with `@AGENTS.md` |
| Cursor | `AGENTS.md` | Native |
| Codex | `AGENTS.md` | Native |
| Antigravity | `AGENTS.md` | Native |
| Gemini CLI | `AGENTS.md` | `.gemini/settings.json` sets `context.fileName` |
| GitHub Copilot | `AGENTS.md` | Native |

## Hooks

All tools call one script: `scripts/agent-hooks/guard.py <tool>`.
It reads the tool's event JSON, decides allow, ask or deny, and answers in that
tool's format. It fails closed: on any error it denies.

| Tool | Hook config | Can block | Can ask | Notes |
|---|---|---|---|---|
| Claude Code | `.claude/settings.json` | Yes | Yes | Also runs for subagents |
| Cursor | `.cursor/hooks.json` | Yes | Yes | Shell, MCP and file reads only. Format not re-verified, see below |
| Codex | `.codex/hooks.json` | Yes | No | Asking comes from `.codex/config.toml`. Needs a trusted project and git |
| Antigravity | `.agents/hooks.json` | Yes | Yes | Works in the CLI. IDE support not confirmed |
| Gemini CLI | `.gemini/settings.json` | Yes | No | Asking comes from `defaultApprovalMode` |

## Approval settings per tool

| Tool | Setting | Where |
|---|---|---|
| Claude Code | Plan mode by default, ask for shell and edits, auto mode and bypass mode disabled | `.claude/settings.json` |
| Codex | `sandbox_mode = "read-only"`, `approval_policy = "on-request"` | `.codex/config.toml` |
| Gemini CLI | `defaultApprovalMode = "plan"`, YOLO disabled | `.gemini/settings.json` |
| Cursor | Turn off auto-run for terminal commands | Cursor app settings (not in repo) |
| Antigravity | Permission preset "Request Review" | Antigravity app settings (not in repo) |

## Known limits

- Hooks check commands by pattern. A delete or a destructive query hidden inside
  a script file that the agent writes and then runs cannot always be caught.
  That is why every command also needs user approval.
- Searching text for words like `DELETE FROM` (for example with `grep`) is blocked too.
  Run such searches yourself.
- The strongest protection is outside the repo:
  - Give AI tools a read-only database user.
  - Turn on branch protection on GitHub.
- Cursor hook format was written from knowledge, because the Cursor docs page
  redirected elsewhere during setup (Dec 2026). Test it once in Cursor.

## Testing the guard

```bash
python3 scripts/agent-hooks/test_guard.py
```

## Adding a new tool

1. Check if it reads `AGENTS.md`. If not, point its rules file to `AGENTS.md`.
2. Add an evaluator and an output format for it in `guard.py`, plus tests.
3. Add its hook config so it calls `guard.py <tool>`.
4. Add a row to the tables above.
