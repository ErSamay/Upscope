# 000: System design

| | |
|---|---|
| **Status** | Ready |
| **Phase** | 0 |
| **Depends on** | |
| **Applies to** | Every spec |

How Upscope works end to end. Every spec follows this document.
If a spec needs to break a rule here, update this document first.

## 1. Product

Upscope watches websites and services and tells people when they go down.

| Concept | Meaning |
|---|---|
| **Check** | One thing we watch, such as a URL, a host or a port. Users call it a "monitor" in the UI |
| **Check result** | The outcome of one run of a check: up or down, response time, error |
| **Incident** | A period when a check was down. Opens on confirmed failure, resolves on recovery |
| **Alert channel** | Where alerts go: email, Slack, webhook and so on |
| **Status page** | A public page that shows the state of chosen checks |
| **Maintenance window** | A planned time when checks are not run and no alerts are sent |
| **Account** | A workspace. Owns every check, channel and page. Has many users |

UI text says "monitor". Code says `Check`. See `docs/decisions/0001-name-checks-not-monitors.md`.

## 2. Big picture

```mermaid
flowchart LR
  user[Browser] -->|HTTPS| web[Web: Rails + Puma]
  visitor[Status page visitor] -->|HTTPS| web
  apiclient[API client] -->|HTTPS + API key| web
  web <--> db[(PostgreSQL 17)]
  web <-->|Turbo Streams| cable[Solid Cable]
  scheduler[Solid Queue scheduler] -->|every 5 s| q[(Job queues in PostgreSQL)]
  q --> wchecks[Workers: checks]
  q --> walerts[Workers: alerts]
  q --> wdefault[Workers: default and maintenance]
  wchecks -->|HTTP, TCP, ICMP| targets[Customer services]
  wchecks --> db
  walerts -->|SMTP, HTTPS| providers[Email, Slack, webhooks]
  wchecks --> cable
```

Everything runs on PostgreSQL. No Redis, no Elasticsearch.
See `docs/decisions/0002-postgres-only-no-elasticsearch.md`.

## 3. Processes

| Process | Command | Does |
|---|---|---|
| Web | `bin/rails server` | Pages, API, public status pages |
| Jobs | `bin/jobs` | Solid Queue supervisor: scheduler, dispatcher, workers |
| CSS | `yarn build:css:* --watch` | Development only |

### Queues

Each queue has its own workers, so slow alerts never delay checks.

| Queue | Jobs | Why separate |
|---|---|---|
| `checks` | `Monitoring::RunCheckJob` | High volume, network bound, time sensitive |
| `alerts` | `Alerting::DeliverAlertJob` | Must not wait behind thousands of checks |
| `default` | Mail, Turbo broadcasts, small tasks | General work |
| `maintenance` | Partitions, retention, reports | Slow, low priority |

The queue layout lives in `upscope-app/config/queue.yml` (spec 005).

## 4. Technology decisions

Each gem is added by the spec that first needs it. Not before.

| Need | Choice | Added in | Why |
|---|---|---|---|
| UI components | `view_component` | 001 | Small tested UI pieces |
| Browser tests | `capybara`, `cuprite` | 001 | System specs, headless Chrome without Selenium |
| User login | `devise` (already installed) | 002 | Same library as admin login. Confirmable, recoverable, lockable |
| Login throttling | Rails `rate_limit` (built in) | 002 | No extra gem. Uses Solid Cache |
| Permissions | `pundit` | 003 | One policy class per resource |
| Pagination | `pagy` | 004 | Fast, small |
| Outbound HTTP | Ruby `Net::HTTP` behind `Monitoring::Http::Client` | 005 | Full control of timeouts, redirects, IP pinning and TLS details. No gem |
| HTTP stubs in tests | `webmock` | 005 | No real network in tests |
| Job dashboard | `mission_control-jobs` | 005 | See queues and failed jobs, behind admin login |
| Charts | Server-rendered SVG components | 008 | No JS chart library. Fast and testable |
| Domain expiry | RDAP over `Net::HTTP`, and `public_suffix` | 015 | Structured JSON instead of parsing WHOIS text. `public_suffix` finds the registrable domain |
| 2FA | `devise-two-factor` | 027 | TOTP on top of Devise |
| Billing | `stripe` | 032 | Payments and subscriptions |

Rules:

- Before adding a gem, check its latest version and that it supports Rails 8.1.
- Record the version used in the spec's **Implementation notes**.

## 5. Multi-tenancy

Every customer record belongs to an `Account`.

- Every domain table has `account_id bigint not null` with a foreign key and an index.
- Tables owned through a parent (for example `check_results` through `checks`) carry `account_id` only if queries need it. The spec decides.
- `Current.account` and `Current.user` are set once per request in `Dashboard::BaseController` (spec 003).
- Load records **only** through the account: `Current.account.checks.find(params[:id])`.
  Never `Check.find(params[:id])` in a dashboard controller.
- A record of another account must return **404**, never 403. This hides that it exists.
- Every request spec has one test that asks for another account's record and expects 404.
- Jobs receive record IDs and load the record. They never trust `Current`.

### Roles (spec 026)

| Role | Can |
|---|---|
| `owner` | Everything, including billing and deleting the account |
| `admin` | Everything except billing and deleting the account |
| `member` | Manage checks, incidents, status pages. No team or billing |
| `notify_only` | Receives alerts. Cannot log in |

Until spec 026, every user is the `owner` of the account created at sign up.

## 6. Data model

```mermaid
erDiagram
  ACCOUNT ||--o{ MEMBERSHIP : has
  USER ||--o{ MEMBERSHIP : has
  ACCOUNT ||--o{ CHECK : owns
  CHECK ||--o{ CHECK_RESULT : produces
  CHECK ||--o{ CHECK_STAT_HOURLY : rolls_up
  CHECK ||--o{ CHECK_STAT_DAILY : rolls_up
  CHECK ||--o{ INCIDENT : has
  INCIDENT ||--o{ INCIDENT_EVENT : timeline
  ACCOUNT ||--o{ ALERT_CHANNEL : owns
  CHECK ||--o{ CHECK_ALERT_CHANNEL : notifies
  ALERT_CHANNEL ||--o{ CHECK_ALERT_CHANNEL : used_by
  INCIDENT ||--o{ ALERT_DELIVERY : sends
  ACCOUNT ||--o{ STATUS_PAGE : owns
  STATUS_PAGE ||--o{ STATUS_PAGE_CHECK : shows
  ACCOUNT ||--o{ MAINTENANCE_WINDOW : owns
```

| Table | Domain | Spec |
|---|---|---|
| `accounts`, `users`, `memberships` | Accounts | 002 |
| `checks` | Monitoring | 004 |
| `check_results` (partitioned) | Monitoring | 005 |
| `check_stats_hourly`, `check_stats_daily` | Monitoring | 005 |
| `incidents`, `incident_events` | Incidents | 006 |
| `alert_channels`, `check_alert_channels`, `alert_deliveries` | Alerting | 007 |
| `status_pages`, `status_page_checks` | StatusPages | 021 |
| `status_page_subscribers` | StatusPages | 023 |
| `maintenance_windows`, `maintenance_window_checks` | Maintenance | 024 |
| `check_groups`, `tags`, `taggings` | Monitoring | 025 |
| `invitations` | Accounts | 026 |
| `sla_policies` | Monitoring | 029 |
| `api_keys` | Accounts | 030 |
| Plans: no table. `config/plans.yml`, `accounts.plan_key` | Accounts | 031 |
| `billing_subscriptions`, `billing_events` | Accounts | 032 |
| `check_location_states` | Monitoring | 034 |
| `admin_audit_events` | Operations | 036 |

### One table for all check types

- `checks` has the shared columns: `account_id`, `name`, `kind`, `target`, `interval_seconds`, `timeout_seconds`, `status`, scheduling columns.
- `kind` is a string enum: `http`, `keyword`, `ping`, `port`, `heartbeat`, and more later.
- Settings that only one kind uses go in `settings jsonb not null default '{}'`.
- Each kind has a settings class in `app/models/check/settings/` (an `ActiveModel` class with typed attributes and validations), for example `Check::Settings::Http`.
- No single table inheritance. A kind never changes the class of the record.

## 7. Check lifecycle

### 7.1 Statuses

Stored in `checks.status` as a string enum.

| Status | Meaning |
|---|---|
| `pending` | Created or resumed, no result yet |
| `up` | Last result passed |
| `verifying` | One failure seen, re-checking before calling it down |
| `down` | Failure confirmed, incident open |
| `paused` | Stopped by the user. Not scheduled |
| `maintenance` | Inside a maintenance window. Not scheduled |

```mermaid
stateDiagram-v2
  [*] --> pending
  pending --> up: pass
  pending --> verifying: fail
  up --> verifying: fail
  verifying --> up: pass
  verifying --> down: fail again (open incident)
  down --> up: pass (resolve incident)
  up --> paused: user pauses
  down --> paused: user pauses (resolve incident)
  paused --> pending: user resumes
  up --> maintenance: window starts
  down --> maintenance: window starts
  maintenance --> pending: window ends
```

Rules:

- **Confirmation:** one failure moves a check to `verifying` and schedules a re-check after `Monitoring::StatusMachine::VERIFY_DELAY` (20 seconds). A second consecutive failure makes it `down`. One result never opens an incident alone.
- **Downtime starts at the first failure**, not at the confirmation. `incidents.started_at` is the time of the first failed result.
- Pausing a `down` check resolves its incident with reason `paused`.
- Status changes happen only in `Monitoring::ApplyResult` (spec 005). Nowhere else writes `checks.status`, except pause, resume and maintenance services.

### 7.2 Scheduling

```mermaid
sequenceDiagram
  participant S as Scheduler (every 5 s)
  participant E as Monitoring::ScheduleDueChecksJob
  participant DB as PostgreSQL
  participant W as Monitoring::RunCheckJob
  participant R as Monitoring::RunCheck
  S->>E: enqueue
  E->>DB: claim due checks (UPDATE ... SKIP LOCKED RETURNING id)
  E->>W: perform_all_later(ids)
  W->>R: call(check)
  R->>R: checker for check.kind
  R->>DB: insert check_result, upsert stats
  R->>R: Monitoring::ApplyResult
```

- `checks.next_check_at timestamptz` decides when a check runs. Indexed with a partial index on active checks.
- `Monitoring::ScheduleDueChecksJob` runs from `config/recurring.yml` with schedule `every 5 seconds`.
- It claims due checks in one statement, so two schedulers never run the same check:

  ```sql
  UPDATE checks
  SET next_check_at = now() + make_interval(secs => interval_seconds)
  WHERE id IN (
    SELECT id FROM checks
    WHERE status NOT IN ('paused', 'maintenance')
      AND next_check_at <= now()
    ORDER BY next_check_at
    LIMIT 1000
    FOR UPDATE SKIP LOCKED
  )
  RETURNING id;
  ```

- `Monitoring::RunCheckJob` has `limits_concurrency to: 1, key: ->(check_id) { check_id }, on_conflict: :discard`. A slow check never runs twice at once.
- A new check gets `next_check_at = now() + random(0..interval)` seconds of jitter, so checks created together do not all fire at the same second.
- The 1000 limit and 5 second schedule are constants in the job. Spec 005 tests them.

### 7.3 Running a check

- `Monitoring::RunCheck#call` picks the checker from `Monitoring::Checkers.for(check.kind)`.
- Every checker returns a `Monitoring::Outcome` value object: `passed`, `response_time_ms`, `status_code`, `error_code`, `error_message`, `details`.
- Checkers never raise for a target failure. A timeout or refused connection is a failed `Outcome` with an `error_code` such as `timeout`, `connection_refused`, `dns_failure`, `ssl_error`, `unexpected_status`.
- Checkers do raise for bugs in our code. The job fails and shows in Mission Control.

### 7.4 After a result

`Monitoring::ApplyResult` runs in one transaction:

1. Insert the `check_results` row.
2. Upsert `check_stats_hourly` and `check_stats_daily` with SQL increments (count, failures, sum, min, max response time).
3. Move the status using the state machine in 7.1.
4. On `verifying`: set `next_check_at` to now plus `VERIFY_DELAY`.
5. On `down`: `Incidents::OpenIncident`. On recovery: `Incidents::ResolveIncident`.

After the commit, alerts are enqueued and Turbo broadcasts are sent. Never inside the transaction.

### 7.5 Alerts

1. `Incidents::OpenIncident` and `Incidents::ResolveIncident` call `Alerting::Dispatch` with the incident and the event (`down` or `up`).
2. `Alerting::Dispatch` finds the channels linked to the check that want this event.
3. It creates one `alert_deliveries` row per channel. A unique index on (`incident_id`, `alert_channel_id`, `event`, `sequence`) makes it safe to run twice.
4. It enqueues `Alerting::DeliverAlertJob` per row.
5. The job calls the channel class in `app/services/alerting/channels/`, and stores `sent_at` or the error.
6. Failures retry with backoff (`retry_on`, 5 attempts). After that the row is `failed` and visible in the incident timeline.

Delay and repeat rules (spec 019) use scheduled jobs that check the incident is still open before sending.

## 8. Uptime math

Uptime is computed from incidents, not by counting results.

```
uptime % = (period - downtime - excluded) / (period - excluded) * 100
```

| Term | Meaning |
|---|---|
| `period` | The time range asked for, clipped to when the check was created |
| `downtime` | Sum of incident time inside the range. An open incident counts until now |
| `excluded` | Paused time and maintenance time inside the range (from spec 024 on) |

- Show 3 decimals below 100% (for example `99.982%`). Show `100%` only when downtime is zero.
- A range with no monitored time shows "No data", never 100%.
- `Monitoring::UptimeCalculator` (spec 008) owns this math. Nothing else computes uptime.

## 9. Storing results

`check_results` grows fastest. 1,000 checks at 60 seconds is about 1.4 million rows a day.

| Decision | Detail |
|---|---|
| Partitioned | `PARTITION BY RANGE (checked_at)`, one partition per month, for example `check_results_2026_12` |
| Primary key | (`id`, `checked_at`). PostgreSQL needs the partition key in the primary key. Rails supports composite keys |
| Schema format | `schema_format: sql` on the `primary` database in `config/database.yml` (Rails 8.1 reads it per database), so `db/structure.sql` keeps the partitioning. `schema.rb` cannot. Queue, cache and cable keep Ruby schemas |
| Partition creation | `Monitoring::CreateResultPartitionsJob` runs daily and makes sure the next 2 months exist |
| Raw retention | Raw results are kept 90 days for everyone. Old partitions are removed by spec 033 |
| Long history | Charts and reports read `check_stats_hourly` (90 days) and `check_stats_daily` (plan retention) |
| Incidents | Kept for the plan's retention period |

Charts never read raw results for ranges longer than 24 hours.

## 10. Live updates

- Pages subscribe with `turbo_stream_from Current.account, :checks`.
- `Monitoring::ApplyResult` broadcasts **only when the status changes**, with `broadcast_replace_later_to`. Not on every result.
- The check detail page reloads itself every 60 seconds with a Turbo morph refresh (spec 008). No broadcast per result.
- Response time numbers on the list refresh with the same 60 second morph refresh. This keeps broadcast volume low.

## 11. Security

| Risk | Rule |
|---|---|
| **SSRF**: a user points a check at our own network | `Monitoring::TargetGuard` resolves the host once, rejects private, loopback, link-local, multicast and reserved IPs (including `169.254.169.254`), then connects to that exact IP with `Net::HTTP#ipaddr=`. Same check on every redirect hop. Off only when `ALLOW_PRIVATE_TARGETS=true`, which is allowed in development and test only |
| Tenant data leaks | Section 5 rules. Policies plus account scoping. 404 for other accounts |
| Secrets (webhook URLs, tokens, API keys of integrations) | Active Record encryption (`encrypts :config`). Keys come from credentials or ENV, never from the repo |
| Our API keys | Store only a SHA-256 digest. Show the key once at creation |
| Status page passwords | `has_secure_password` |
| Brute force | `rate_limit` on sign in, sign up, password reset and API |
| Mass assignment | Strong parameters in every controller, listed per spec |
| XSS | ERB escapes by default. Never `html_safe` or `raw` on user input |
| Outbound alert content | Escape user text for each channel format (Slack, Discord markdown) |

## 12. Conventions for every spec

### Code

- Follow `docs/architecture.md` for folders and size rules.
- Services: `Domain::VerbNoun`, one public method `call`, return a value or a `Result` object. They raise only for programmer errors.
- Enums are string backed: `enum :status, { up: "up", down: "down" }, validate: true`. Readable in SQL and safe to reorder.
- Times are stored in UTC (`timestamptz`). Shown in the user's timezone (`users.timezone`, default from the account).
- Money is stored in cents as an integer.
- No soft delete. Deleting a check removes its data through a background job (spec 004 and 033).
- Every foreign key has a database constraint and an index. One exception: `check_results.check_id` (spec 005 explains why).
- Every `NOT NULL` rule in the model also exists in the database.

### Controllers and views

- Only the 7 REST actions. Extra actions become small controllers, for example `Dashboard::Checks::PausesController#create`.
- Dashboard controllers inherit `Dashboard::BaseController` (login, `Current`, Pundit).
- Forms use `form_with` and the UI form components from spec 001.
- Success and error messages use flash and the `Ui::FlashComponent`.
- Lists use `pagy`, 25 items per page by default.
- All UI text comes from `config/locales/en/`. No hard-coded strings in views.
- Every list has an empty state. Every form shows field errors next to the field.

### Frontend

- Hotwire first: Turbo Frames and Streams before custom JavaScript.
- One Stimulus controller per behavior, under 100 lines.
- Dark theme first, matching the research. Tokens come from spec 001.

### Tests

| Type | Where | Rule |
|---|---|---|
| Model | `spec/models/` | Validations, associations, scopes, enum values |
| Service | `spec/services/` | Every branch of `call` |
| Job | `spec/jobs/` | Enqueues and calls the right service |
| Request | `spec/requests/` | Every action: success, invalid input, not logged in, other account returns 404 |
| Component | `spec/components/` | Renders each variant |
| System | `spec/system/` | The main user flow of the spec, in a real browser |

- Use FactoryBot. Factories stay minimal and valid.
- No real network in tests. `webmock` blocks it from spec 005 on.
- Use `travel_to` for anything time based.

## 13. Scale targets for v1

| Metric | Target |
|---|---|
| Active checks | 5,000 at a 60 second interval (about 83 checks per second) on one jobs server |
| Check start delay | Within 10 seconds of `next_check_at` |
| Alert delay | Under 30 seconds after an incident opens |
| Dashboard page | Under 300 ms server time with 500 checks in the account |

Spec 005 sets the worker thread counts to meet these numbers. Revisit when traffic grows.

## 14. Observability

| Need | Tool |
|---|---|
| Health check | `GET /up` (exists) |
| Jobs and failures | Mission Control Jobs at `/admin/jobs`, admin login required (spec 005) |
| Logs | Rails logs with `account_id` and `check_id` tags in jobs |
| Errors | Rails error reporter (`Rails.error`). An external service is chosen later |

## 15. Not in v1

- Real-time multi-region consensus (spec 034 adds simple multi-location).
- SMS and voice calls. They need a paid provider. Decided later.
- Mobile apps and push notifications.
- Full text search over results or logs.

## Open questions

None.

## Implementation notes

None yet.
