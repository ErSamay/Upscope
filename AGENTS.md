# AGENTS.md

Single source of truth for every AI coding tool working in this repository
(Claude Code, Cursor, Codex, Antigravity, Gemini CLI, Copilot and others).

Edit rules here only. Tool-specific files point to this file.

## Project

**Name:** Upscope

**Status:** Initial setup.

**Stack:** Ruby 3.4, Rails 8.1, PostgreSQL 17 (Docker), Tailwind CSS v4, Hotwire,
ActiveAdmin 4 (beta) with Devise, RSpec.

## Core Rules

- All files in this repo are written in English (code, comments, docs, commit messages).
- Do not use em-dashes in any file. Use a comma or a period.
- Understand the full requirement before writing code. Ask if something is unclear.
- Verify facts and APIs before using them. Do not guess.
- Keep changes small and focused on the task. Do not refactor unrelated code.
- Do not commit secrets (.env, keys, credentials). Use `.env.example` for placeholders.
- Commit or push only when the user asks.

## Structure

| Path | What |
|---|---|
| `upscope-app/` | Rails application |
| `upscope-app/app/admin/` | ActiveAdmin resources |
| `upscope-app/compose.yaml` | Local PostgreSQL |
| `scripts/agent-hooks/` | Guardrail hooks for AI tools |
| `docs/` | Project docs |

## Commands

Run all Rails commands from `upscope-app/`.

| Task | Command |
|---|---|
| Start database | `docker compose up -d` |
| Install gems | `bundle install` (gems go to `vendor/bundle`) |
| Install JS packages | `yarn install` |
| Prepare database | `bin/rails db:prepare` |
| Seed admin user | `bin/rails db:seed` |
| Run app (server + CSS watch) | `bin/dev` |
| Build CSS once | `yarn build:css` |
| Tests | `bundle exec rspec` |
| Lint | `bin/rubocop` |
| Security checks | `bin/brakeman` and `bin/bundler-audit` |

## Rails Conventions

- Follow `docs/architecture.md` for where code goes and file size rules.
- Record big decisions in `docs/decisions/` (one numbered file each).
- Secrets go in `upscope-app/.env` (git ignored). Add every new key to `.env.example`.
- Use `strong_migrations` safe patterns. Never bypass it with `safety_assured` without user approval.
- Write a spec for every new model and request flow.
- Admin pages live in `app/admin/`. Admin URL: `http://localhost:3000/admin`.
- Dev emails open at `http://localhost:3000/letter_opener`.

## Guardrails

These rules apply to every agent and every subagent. They are not optional.
Hooks in `scripts/agent-hooks/guard.py` enforce most of them. The rest depend on you.

### 1. Plan first, then wait for "go"

- For any task, first share a plan with the user.
- Do not create, edit or execute anything until the user approves the plan and says "go".
- Reading files inside the project is fine before approval.

### 2. Ask before executing

- Every shell command, script and MCP tool call needs user approval.
- Every file creation or edit needs user approval.

### 3. Git: branch and add only

- Allowed: create a branch, `git status`, `git diff`, `git log`, `git add`.
- Before `git add`, review every change and show the user a short summary.
- After adding, give the user a commit message. The user commits.
- Never commit, push, merge, rebase, pull, tag or open a pull request.
- Never discard work (`git reset --hard`, `git restore`, `git checkout -- .`, `git clean`, `git stash drop`).

### 4. Database: no destructive operations

- Never run DELETE, DROP, TRUNCATE, ALTER ... DROP, or any reset, flush or drop command.
- This applies to every path: shell, scripts, MCP tools, ORMs, migrations and code you run.
- If one is needed, explain why and give the exact query to the user. The user runs it.

### 5. Stay inside the project folder

- Do not read, write or run anything outside this folder.
- No absolute paths outside the project, no `..` that leaves it, no `~`.

### 6. Never delete files

- No `rm`, `rmdir`, `unlink`, `git rm`, `find -delete`, or delete calls from scripts.
- If a file should be removed, tell the user. The user deletes it.

### 7. Never work around a guard

- If a hook blocks an action, stop and tell the user what was blocked and why.
- Do not retry the same action in another form (another command, a script, another tool).
- Do not edit guardrail files (this file, `CLAUDE.md`, hook configs, `scripts/agent-hooks/`)
  unless the user asks for that exact change.

See `docs/ai-tools.md` for how each tool is wired.
