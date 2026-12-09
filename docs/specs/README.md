# Specs

Upscope is built one spec at a time, in order.
Each spec is a vertical slice: data, backend, pages and tests for one feature.
A spec is finished before the next one starts.

## Read first

| File | Why |
|---|---|
| `AGENTS.md` | Rules and guardrails for every agent |
| `docs/architecture.md` | Where code goes, size rules |
| `docs/specs/000-system-design.md` | How the whole system works. Every spec builds on it |
| `docs/specs/_template.md` | The format every spec follows |

## Rules

1. **One spec at a time.** Work only on the spec you were given.
2. **In order.** A spec starts only when every spec in its "Depends on" list is `Done`.
3. **No pulling work forward.** If something belongs to a later spec, leave it. Do not build "just a little" of it.
4. **The spec is the source of truth.** If code and spec disagree, the spec wins.
5. **Unclear or wrong spec: stop.** Ask the user. Fix the spec first, then the code.
6. **Scope changes go into the spec file**, in the same change as the code.
7. **Exact names.** Use the class, file, table, column and route names the spec gives. Do not rename.

## How an agent implements a spec

1. Read the files in "Read first", then the spec.
2. Check that every dependency is `Done` in the index below.
3. Share a short plan with the user. Wait for "go" (guardrail 1 in `AGENTS.md`).
4. Set the spec status to `In progress` in the index.
5. Work through the spec's **Tasks** in order. Keep tests green after each task.
6. Run the full checks from `upscope-app/`:
   - `bundle exec rspec`
   - `bin/rubocop`
   - `bin/brakeman --no-pager`
   - `bin/rails zeitwerk:check`
7. Tick every box in **Done when**. If a box cannot be ticked, the spec is not done.
8. Write anything that differed from the plan in the spec's **Implementation notes**.
9. Set the status to `Done` in the index.
10. Stop. Give the user a summary of the change and a commit message. Do not start the next spec.

## How to write a spec

- Copy `_template.md` to `NNN-short-name.md`. Numbers have three digits.
- Name everything exactly: classes, files, tables, columns, routes, UI text.
- Decide. Do not write "maybe" or "could". Put real doubts in **Open questions**.
- A spec is `Ready` only when **Open questions** is empty.
- Keep a spec small enough to finish in one focused session. Split it if not.
- A big decision that affects many specs also gets an ADR in `docs/decisions/`.

## Status values

| Status | Meaning |
|---|---|
| `Planned` | Listed, not written yet |
| `Draft` | Written, waiting for user review |
| `Ready` | Reviewed, no open questions, can be built |
| `In progress` | Being built |
| `Done` | Built, every "Done when" box ticked |

## Index

### Phase 0: Foundation

| # | Spec | Depends on | Status |
|---|---|---|---|
| 000 | [System design](000-system-design.md) | | Ready |
| 001 | [UI foundation: design tokens, base components, test setup](001-ui-foundation.md) | 000 | Ready |
| 002 | [Sign up, log in, email confirmation, password reset](002-auth.md) | 001 | Ready |
| 003 | [App shell: sidebar, account menu, empty dashboard, tenancy](003-app-shell.md) | 002 | Ready |

### Phase 1: Monitoring core (MVP)

| # | Spec | Depends on | Status |
|---|---|---|---|
| 004 | [HTTP check: create, edit, list, delete (no checking yet)](004-http-check-crud.md) | 003 | Ready |
| 005 | [Check engine: scheduler, HTTP checker, results, state machine, live status](005-check-engine.md) | 004 | Ready |
| 006 | [Incidents: open, resolve, list, detail](006-incidents.md) | 005 | Ready |
| 007 | [Email alerts on down and up](007-email-alerts.md) | 006 | Ready |
| 008 | [Check detail page: uptime, response time chart, incidents](008-check-detail.md) | 007 | Ready |
| 009 | [Checks list: search, filters, pause and resume, bulk actions](009-checks-list.md) | 008 | Ready |
| 010 | [Dashboard overview stats](010-dashboard-stats.md) | 009 | Ready |

### Phase 2: Check types

| # | Spec | Depends on | Status |
|---|---|---|---|
| 011 | [Keyword check and the check type framework](011-keyword-check.md) | 010 | Ready |
| 012 | [Ping check](012-ping-check.md) | 011 | Ready |
| 013 | [Port check](013-port-check.md) | 012 | Ready |
| 014 | [Heartbeat check](014-heartbeat-check.md) | 013 | Ready |
| 015 | [SSL certificate and domain expiry (RDAP), expiry reminders](015-ssl-domain-expiry.md) | 014 | Ready |
| 016 | [Advanced HTTP: method, headers, body, auth, status codes, slow response, encryption](016-advanced-http.md) | 015 | Ready |

### Phase 3: Alerting

| # | Spec | Depends on | Status |
|---|---|---|---|
| 017 | [Alert channels: Slack, Discord, Telegram, Teams (Workflows), Google Chat](017-alert-channels.md) | 016 | Ready |
| 018 | [Webhooks: signed JSON, versioned payload](018-webhooks.md) | 017 | Ready |
| 019 | [Alert rules: delay and repeat](019-alert-delay-repeat.md) | 018 | Ready |
| 020 | [Alert storm protection](020-alert-storm-protection.md) | 019 | Ready |

### Phase 4: Status pages

| # | Spec | Depends on | Status |
|---|---|---|---|
| 021 | [Status page builder and public page](021-status-pages.md) | 020 | Ready |
| 022 | [Branding, custom domain (Caddy on-demand TLS), password, search engine opt-out](022-status-page-branding-domain.md) | 021 | Ready |
| 023 | [Status page subscribers (double opt-in)](023-status-page-subscribers.md) | 022 | Ready |

### Phase 5: Account and team

| # | Spec | Depends on | Status |
|---|---|---|---|
| 024 | [Maintenance windows](024-maintenance-windows.md) | 023 | Ready |
| 025 | [Monitor groups and tags](025-groups-and-tags.md) | 024 | Ready |
| 026 | [Team members, roles, invitations, workspace switching](026-team-and-roles.md) | 025 | Ready |
| 027 | [Settings: profile, workspace, password, 2FA, delete](027-settings.md) | 026 | Ready |
| 028 | [Monthly email reports](028-monthly-reports.md) | 027 | Ready |
| 029 | [SLA policies](029-sla-policies.md) | 028 | Ready |

### Phase 6: Platform

| # | Spec | Depends on | Status |
|---|---|---|---|
| 030 | [Public REST API and API keys](030-public-api.md) | 029 | Ready |
| 031 | [Plans and limits](031-plans-and-limits.md) | 030 | Ready |
| 032 | [Billing with Stripe](032-billing-stripe.md) | 031 | Ready |
| 033 | [Data retention jobs](033-data-retention.md) | 032 | Ready |
| 034 | [Multi-location checks](034-multi-location.md) | 033 | Ready |
| 035 | [Third-party service status checks](035-service-status-checks.md) | 034 | Ready |
| 036 | [Admin panel tools for operators](036-admin-tools.md) | 035 | Ready |
