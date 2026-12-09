# 005: Check engine

| | |
|---|---|
| **Status** | Done |
| **Phase** | 1 |
| **Depends on** | 004 |
| **Domain** | Monitoring |

## Goal

HTTP monitors run on their interval. Each run is stored as a result, rolled up into hourly and
daily stats, and moves the monitor through the status machine from spec 000 §7.1.
The monitors list shows status changes live, without a page refresh.
After this spec, Upscope really monitors. Incidents and alerts plug in through one hook (spec 006).

## Prerequisites (user, once)

| Need | Why | How |
|---|---|---|
| `pg_dump` version 17 on `PATH` | The primary database switches to `structure.sql`. Rails runs `pg_dump` after every migration, and `pg_dump` must not be older than the server (17). The machine has 14 today | `brew install libpq` and add its `bin` folder to `PATH`, or `brew install postgresql@17`. Check with `pg_dump --version` |
| Chrome or Chromium | System specs (from spec 001) | Already needed |

The agent stops and asks the user if `pg_dump --version` is below 17.

## Out of scope

- Incidents. Spec 006 uses the hook in `Monitoring::ApplyResult`.
- Alerts. Spec 007.
- Charts and the detail page. Spec 008.
- Pause, resume, search, filters. Spec 009.
- Keyword, ping, port and other kinds. Specs 011 to 015.
- Custom method, headers, status codes, slow response. Spec 016.
- Multiple locations. Spec 034.
- Removing old partitions. Spec 033.

## User flow

1. User creates a monitor for `https://example.com` (spec 004). Status "Not checked yet".
2. Within one interval, the status dot on `/monitors` turns green "Up" without a reload.
3. The site goes down. On the next run the status turns amber "Verifying".
4. About 20 seconds later it is checked again. Still failing: red "Down".
5. The site comes back. On the next run: green "Up".

## Pages and UI

### Routes

| Method | Path | Controller#action | Page or result |
|---|---|---|---|
| GET | `/admin/jobs` | `MissionControl::Jobs::Engine` | Jobs dashboard. Admin login required |

In `config/routes/admin.rb`, **before** `ActiveAdmin.routes(self)`:

```ruby
authenticate :admin_user do
  mount MissionControl::Jobs::Engine, at: "/admin/jobs"
end
```

`config/initializers/mission_control.rb`: `Rails.application.config.mission_control.jobs.http_basic_auth_enabled = false`.

### Monitors list, live

- Move the table row of spec 004 into a partial `app/views/dashboard/checks/_check.html.erb`.
  The `<tr>` has `id="<%= dom_id(check) %>"`.
- The list page adds `<%= turbo_stream_from Current.account, :checks %>`.
- Add a "Last checked" column: relative time ("2 min ago") from `last_checked_at`, or "Never".
  Use `time_ago_in_words` inside a `<time datetime>` tag.
- When a status changes, the row is replaced (see Broadcasts). No other UI changes.

## Data

### Database config

`config/database.yml`:

- `development` and `test` become multi-database configs like `production`:
  - `primary` with `schema_format: sql`.
  - `development` also gets `queue` (`upscope_app_development_queue`, `migrations_paths: db/queue_migrate`)
    and `cable` (`upscope_app_development_cable`, `migrations_paths: db/cable_migrate`).
  - `test` gets only `primary`. Tests use the `:test` job and cable adapters.
- `production.primary` also gets `schema_format: sql`. `queue`, `cache` and `cable` keep the Ruby schema format.
- Rails 8.1 reads `schema_format` per database config. Do **not** set the global `config.active_record.schema_format`.

After `bin/rails db:prepare`, `db/structure.sql` exists and `db/schema.rb` is no longer updated.
Leave `db/schema.rb` in place and tell the user it can be deleted (guardrail 6: agents never delete files).

`config/environments/development.rb`:

```ruby
config.active_job.queue_adapter = :solid_queue
config.solid_queue.connects_to = { database: { writing: :queue } }
```

`config/environments/test.rb`: `config.active_job.queue_adapter = :test`.

`config/cable.yml`: `test` uses `async`, so system specs (Capybara runs the app server in the same process)
receive broadcasts. `development` uses `solid_cable` with `connects_to: { database: { writing: :cable } }`
and `polling_interval: 0.1.seconds`, like production. The `async` adapter cannot carry broadcasts
from the jobs process to the browser.


### Tables

`check_results` (partitioned)

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | bigserial | no | | Part of the PK |
| `checked_at` | timestamptz | no | | Partition key. Part of the PK |
| `check_id` | bigint | no | | **No foreign key** (see below) |
| `passed` | boolean | no | | |
| `response_time_ms` | integer | yes | | Null when no response |
| `status_code` | integer | yes | | HTTP status of the final response |
| `error_code` | string | yes | | From the error code list |
| `error_message` | string | yes | | Max 500 chars, truncated |
| `details` | jsonb | no | `{}` | `resolved_ip`, `redirects`, `final_url` |

- `PRIMARY KEY (id, checked_at)`. PostgreSQL requires the partition key in the primary key.
- `PARTITION BY RANGE (checked_at)`. Monthly partitions named `check_results_YYYY_MM`, bounds in UTC.
- Index `index_check_results_on_check_id_and_checked_at` on (`check_id`, `checked_at DESC`), created on the parent so every partition gets it.
- No foreign key to `checks`: deleting a check must not scan or delete millions of rows. Orphan rows are never read and leave with their partition (spec 000 §9, spec 004).

`check_stats_hourly`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | bigint | no | | PK |
| `check_id` | bigint | no | | FK to `checks`, `on_delete: :cascade` |
| `bucket_start` | timestamptz | no | | Start of the UTC hour |
| `checks_count` | integer | no | `0` | |
| `failures_count` | integer | no | `0` | |
| `responses_count` | integer | no | `0` | Results that have a response time |
| `response_time_sum_ms` | bigint | no | `0` | |
| `response_time_min_ms` | integer | yes | | |
| `response_time_max_ms` | integer | yes | | |

Unique index `index_check_stats_hourly_on_check_id_and_bucket_start`.

`check_stats_daily`: same columns, with `bucket_date date` (UTC day) in place of `bucket_start`.
Unique index on (`check_id`, `bucket_date`).

Daily buckets are UTC days. Charts in other timezones accept this small shift. Spec 008 notes it in the UI.

### Migrations

1. `CreateCheckResults`. Raw SQL inside `safety_assured { execute <<~SQL ... SQL }`: the parent table, the
   primary key, the index, and partitions for the current month and the next 2 months.
   `strong_migrations` blocks `execute` by default. **This spec, once marked `Ready` by the user, is the
   user's approval for `safety_assured` in this one migration only.** It creates new tables only.
   Write a matching `down` that drops the parent table, so the migration is reversible.
2. `CreateCheckStatsHourly`. Normal `create_table`.
3. `CreateCheckStatsDaily`. Normal `create_table`.

### Models

| Model | File | Notes |
|---|---|---|
| `CheckResult` | `app/models/check_result.rb` | `belongs_to :check`. Composite primary key is read from the database. `scope :recent, -> { order(checked_at: :desc) }`. No validations: rows are written only by `ApplyResult` |
| `CheckStatHourly` | `app/models/check_stat_hourly.rb` | `self.table_name = "check_stats_hourly"`. `belongs_to :check` |
| `CheckStatDaily` | `app/models/check_stat_daily.rb` | `self.table_name = "check_stats_daily"`. `belongs_to :check` |

`Check`: add `has_many :check_results` (no `dependent:`), `has_many :hourly_stats, class_name: "CheckStatHourly"`,
`has_many :daily_stats, class_name: "CheckStatDaily"`. The database cascades the stats.

## Backend

### Overview

```
recurring (every 5 s)
  -> Monitoring::ScheduleDueChecksJob          queue: default
       -> Monitoring::ClaimDueChecks            returns check ids, moves next_check_at
       -> Monitoring::RunCheckJob (bulk)        queue: checks
            -> Monitoring::RunCheck
                 -> Monitoring::Checkers.for(kind).new(check).call  -> Monitoring::Outcome
                 -> Monitoring::ApplyResult                          -> Monitoring::Transition
                 -> after commit: broadcast if status changed, Monitoring::Hooks.after_transition(transition, outcome)
recurring (daily)
  -> Monitoring::CreateResultPartitionsJob     queue: maintenance
```

### Classes

| Class | File | Responsibility |
|---|---|---|
| `Monitoring::ClaimDueChecks` | `app/services/monitoring/claim_due_checks.rb` | Atomically claims due checks and returns their ids |
| `Monitoring::ScheduleDueChecksJob` | `app/jobs/monitoring/schedule_due_checks_job.rb` | Claims in batches and enqueues runs |
| `Monitoring::RunCheckJob` | `app/jobs/monitoring/run_check_job.rb` | Loads the check, calls `RunCheck` |
| `Monitoring::RunCheck` | `app/services/monitoring/run_check.rb` | Runs the checker, applies the result, fires after-commit work |
| `Monitoring::Outcome` | `app/models/monitoring/outcome.rb` | `Data.define(:passed, :response_time_ms, :status_code, :error_code, :error_message, :details)` with `self.pass(...)` and `self.fail(...)` builders |
| `Monitoring::ErrorCodes` | `app/models/monitoring/error_codes.rb` | The list of error codes and their UI labels |
| `Monitoring::Checkers` | `app/services/monitoring/checkers.rb` | `for(kind)` returns the checker class. Raises `KeyError` for an unknown kind |
| `Monitoring::Checkers::HttpChecker` | `app/services/monitoring/checkers/http_checker.rb` | Uses `Http::Client`, maps the response or error to an `Outcome` |
| `Monitoring::Http::Client` | `app/services/monitoring/http/client.rb` | One GET with SSRF guard, redirects, timeouts, capped body read |
| `Monitoring::TargetGuard` | `app/services/monitoring/target_guard.rb` | Resolves a host and rejects blocked IPs |
| `Monitoring::StatusMachine` | `app/models/monitoring/status_machine.rb` | Pure function: current state plus outcome gives the next state |
| `Monitoring::Transition` | `app/models/monitoring/transition.rb` | `Data.define(:check_id, :from, :to, :at, :first_failure_at)` with `changed?`, `went_down?`, `recovered?` |
| `Monitoring::ApplyResult` | `app/services/monitoring/apply_result.rb` | Transaction: result row, stats, status update. Returns a `Transition` |
| `Monitoring::RecordStats` | `app/services/monitoring/record_stats.rb` | The two upserts |
| `Monitoring::Hooks` | `app/services/monitoring/hooks.rb` | `self.after_transition(transition, outcome)`. Does nothing in this spec. Spec 006 fills it |
| `Monitoring::BroadcastCheck` | `app/services/monitoring/broadcast_check.rb` | Replaces the list row through Turbo Streams |
| `Monitoring::CreateResultPartitions` | `app/services/monitoring/create_result_partitions.rb` | Creates missing monthly partitions |
| `Monitoring::CreateResultPartitionsJob` | `app/jobs/monitoring/create_result_partitions_job.rb` | Calls the service |

### `Monitoring::ClaimDueChecks`

- `call(limit: 1000)` runs the `UPDATE ... WHERE id IN (SELECT ... FOR UPDATE SKIP LOCKED) RETURNING id`
  statement from spec 000 §7.2, with `limit` bound as a parameter. Returns an array of ids.
- Use `Check.connection.select_values` with a sanitized SQL string. No string interpolation of values.

### `Monitoring::ScheduleDueChecksJob`

- `queue_as :default`.
- Constants: `BATCH_SIZE = 1000`, `MAX_BATCHES = 5`.
- Loop up to `MAX_BATCHES`: claim a batch, enqueue with
  `ActiveJob.perform_all_later(ids.map { Monitoring::RunCheckJob.new(it) })`, stop when a batch is smaller than `BATCH_SIZE`.
- Log the number of checks enqueued, tagged `[scheduler]`.

### `Monitoring::RunCheckJob`

- `queue_as :checks`.
- `limits_concurrency to: 1, key: ->(check_id) { check_id }, duration: 2.minutes, on_conflict: :discard`.
- `discard_on ActiveRecord::RecordNotFound` (check deleted after it was claimed).
- `perform(check_id)`: find the check. Return early if it is `paused` or `maintenance`. Else `Monitoring::RunCheck.new(check).call`.
- Tag logs with `check_id` and `account_id`.

### `Monitoring::RunCheck#call`

1. `checked_at = Time.current`.
2. `outcome = Monitoring::Checkers.for(check.kind).new(check).call`.
3. `transition = Monitoring::ApplyResult.new(check, outcome, checked_at).call`.
4. If `transition` is nil (check paused meanwhile), stop.
5. If `transition.changed?`: `Monitoring::BroadcastCheck.new(check).call`.
6. `Monitoring::Hooks.after_transition(transition, outcome)`.

Steps 5 and 6 run after `ApplyResult` committed. Never inside its transaction.

### `Monitoring::Http::Client`

Input: `url`, `timeout:` (seconds), `max_redirects: 5`, `max_body_bytes: 1_048_576`.
Output: a `Monitoring::Http::Response` value (`status`, `headers`, `body`, `final_url`, `redirects`, `resolved_ip`, `elapsed_ms`).
Raises only the client's own error classes (below). The checker turns them into outcomes.

Steps for each hop (first request and each redirect):

1. Parse the URL. Only `http` and `https`.
2. `ip = Monitoring::TargetGuard.new(uri.host).resolve!`.
3. `Net::HTTP.new(uri.host, uri.port)`, then `http.ipaddr = ip.to_s` so the connection goes to the checked IP, while TLS SNI and the `Host` header still use the host name.
4. `use_ssl` for https, `verify_mode = OpenSSL::SSL::VERIFY_PEER`.
5. `open_timeout`, `read_timeout`, `write_timeout`, `ssl_timeout` all set to `timeout`.
6. `GET` with headers `User-Agent: UpscopeBot/1.0`, `Accept: */*`, `Accept-Encoding: identity`.
7. Read the body in chunks with `read_body`, stop after `max_body_bytes`.
8. On 301, 302, 303, 307 or 308 with a `Location` header: resolve it against the current URL and repeat from step 1. After `max_redirects`, raise `TooManyRedirects`.
9. Measure `elapsed_ms` with `Process.clock_gettime(Process::CLOCK_MONOTONIC)` over all hops. If it passes `timeout` between hops, raise `Timeout`.

Errors (all under `Monitoring::Http::Error`): `Timeout`, `ConnectionRefused`, `ConnectionReset`, `DnsFailure`, `SslError`, `TooManyRedirects`, `BlockedTarget`, `InvalidUrl`.
Map Ruby errors as follows: `Net::OpenTimeout`, `Net::ReadTimeout`, `Net::WriteTimeout` to `Timeout`. `Errno::ECONNREFUSED` to `ConnectionRefused`. `Errno::ECONNRESET`, `EOFError` to `ConnectionReset`. `OpenSSL::SSL::SSLError` to `SslError`. `Errno::EHOSTUNREACH`, `Errno::ENETUNREACH` to `ConnectionRefused` with the original message.

### `Monitoring::TargetGuard`

- `resolve!` returns one `IPAddr`.
- If the host is an IP literal: use it.
- Else resolve with `Resolv::DNS.open { |dns| dns.timeouts = 3; dns.getaddresses(host) }` (A and AAAA). `Resolv::DNS` does not read `/etc/hosts`, which is what we want in production.
- No addresses: raise `DnsFailure`.
- If **any** address is blocked by `Monitoring::BlockedNetworks` (spec 004): raise `BlockedTarget`. One private record is enough to refuse.
- Return the first IPv4 address, or the first IPv6 address if there is no IPv4.
- If `ENV["ALLOW_PRIVATE_TARGETS"] == "true"`, skip the blocked check, and use `Addrinfo.getaddrinfo` so `localhost` works in development.

### `Monitoring::Checkers::HttpChecker`

- `call` returns `Outcome.pass(...)` when the final status is 200 to 399, else `Outcome.fail(error_code: "unexpected_status", ...)`.
- Rescues each `Monitoring::Http::Error` and returns `Outcome.fail` with the matching error code.
- `details`: `{ resolved_ip:, redirects:, final_url: }`.
- Does not rescue other errors. A bug fails the job and shows in Mission Control.

### Error codes (`Monitoring::ErrorCodes`)

| Code | Label in UI |
|---|---|
| `timeout` | Timeout |
| `connection_refused` | Connection refused |
| `connection_reset` | Connection reset |
| `dns_failure` | DNS lookup failed |
| `ssl_error` | SSL error |
| `too_many_redirects` | Too many redirects |
| `blocked_target` | Address not allowed |
| `invalid_url` | Invalid URL |
| `unexpected_status` | HTTP %{code} |

Labels go in `config/locales/en/monitoring.en.yml`.

### `Monitoring::StatusMachine`

Pure Ruby. No database access. Fully unit tested.

`Monitoring::StatusMachine.next(status:, consecutive_failures:, passed:)` returns
`{ status:, consecutive_failures:, verify: true/false }`.

| Current status | Outcome | Next status | `consecutive_failures` | `verify` |
|---|---|---|---|---|
| `pending`, `up`, `verifying`, `down` | pass | `up` | 0 | false |
| `pending`, `up` | fail | `verifying` | 1 | true |
| `verifying` | fail | `down` (when failures reach `CONFIRMATIONS = 2`) | +1 | false |
| `down` | fail | `down` | +1 | false |
| `paused`, `maintenance` | any | unchanged | unchanged | false |

Constants on `Monitoring::StatusMachine`: `CONFIRMATIONS = 2`, `VERIFY_DELAY = 20.seconds`.
Spec 000 §7.1 already refers to these constants.

### `Monitoring::ApplyResult#call`

In one `Check.transaction`:

1. `check.lock!` (row lock, so a pause from the UI cannot interleave).
2. If the check is now `paused` or `maintenance`: return `nil` and write nothing.
3. Insert the `CheckResult` with `checked_at` and the outcome fields. Truncate `error_message` to 500.
4. `Monitoring::RecordStats.new(check, outcome, checked_at).call`.
5. `next_state = Monitoring::StatusMachine.next(...)`.
6. Update the check in one `update_columns` call:
   - `status`, `consecutive_failures`, `last_checked_at = checked_at`, `last_response_time_ms`.
   - `status_changed_at = checked_at` if the status changed.
   - `first_failure_at = checked_at` when going from no failures to 1. Back to `nil` on pass.
   - If `verify`: `next_check_at = [next_check_at, checked_at + VERIFY_DELAY].min`.
7. Return `Monitoring::Transition.new(check_id:, from:, to:, at: checked_at, first_failure_at:)`.
   `first_failure_at` is the value **before** a pass clears it, so spec 006 can use it as the incident start.

`update_columns` skips validations and callbacks on purpose: these are system columns.

### `Monitoring::RecordStats`

Two `upsert` calls (`CheckStatHourly.upsert`, `CheckStatDaily.upsert`) with `unique_by` the unique index and
`on_duplicate: Arel.sql(...)` that adds to the counts and sums, and uses `LEAST` and `GREATEST` for min and max.
`LEAST` and `GREATEST` ignore `NULL` in PostgreSQL, so a failure without a response time does not reset them.
A result without `response_time_ms` adds 0 to `responses_count` and `response_time_sum_ms`.

### `Monitoring::BroadcastCheck`

`Turbo::StreamsChannel.broadcast_replace_later_to([check.account, :checks], target: dom_id(check), partial: "dashboard/checks/check", locals: { check: check })`.
`broadcast_replace_later_to` renders in a job on the `default` queue.

### `Monitoring::CreateResultPartitions`

- `call(months_ahead: 2)` makes sure partitions exist for the current UTC month and the next `months_ahead` months.
- For each month, `CREATE TABLE IF NOT EXISTS check_results_YYYY_MM PARTITION OF check_results FOR VALUES FROM ('YYYY-MM-01 00:00:00+00') TO ('<next month>-01 00:00:00+00')`.
- Table names and dates come only from computed `Date` values, never from input. Quote the name with `connection.quote_table_name`.

### Configuration

`config/recurring.yml`, under both `development` and `production`:

```yaml
schedule_due_checks:
  class: Monitoring::ScheduleDueChecksJob
  schedule: every 5 seconds
create_result_partitions:
  class: Monitoring::CreateResultPartitionsJob
  queue: maintenance
  schedule: every day at 3am
```

Keep the existing `clear_solid_queue_finished_jobs` task and add it to `development` too. The scheduler creates many finished jobs.

`config/queue.yml`, `default` section:

```yaml
dispatchers:
  - polling_interval: 1
    batch_size: 500
workers:
  - queues: [ checks ]
    threads: <%= ENV.fetch("CHECK_THREADS", 10) %>
    processes: <%= ENV.fetch("CHECK_PROCESSES", 1) %>
    polling_interval: 0.1
  - queues: [ alerts ]
    threads: 3
    polling_interval: 0.1
  - queues: [ default, maintenance, solid_queue_recurring ]
    threads: 3
    polling_interval: 0.5
```

- Database pool: each worker thread holds a connection. Make sure `max_connections` (or `pool`) for `primary` and `queue`
  is at least `CHECK_THREADS + 10`. Add `CHECK_THREADS` and `CHECK_PROCESSES` to `.env.example`.
- Production target (spec 000 §13): `CHECK_THREADS=25`, `CHECK_PROCESSES=2`. Write this in `.env.example` comments.

`Procfile.dev`: add `jobs: bin/jobs`.

### Gems

| Gem | Group | Note |
|---|---|---|
| `mission_control-jobs` | default | Latest 1.x |
| `webmock` | test | Latest. `require "webmock/rspec"` in `rails_helper.rb`, `WebMock.disable_net_connect!(allow_localhost: true)` (localhost for Cuprite) |

### Seeds

`db/seeds/development/checks.rb`, loaded from `db/seeds.rb` in development:
three monitors on the demo account, `https://example.com`, `https://httpbin.org/status/503` (stays down) and
`https://www.google.com`, all at 60 seconds. Create only if missing.

## Edge cases

| Case | Expected behavior |
|---|---|
| Two schedulers run at the same time | `SKIP LOCKED` gives each check to one of them only |
| Check deleted after claim | `RunCheckJob` discards quietly |
| Check paused while running | `ApplyResult` sees `paused` under the lock and writes nothing |
| Slow check still running at the next claim | Second job is discarded by the concurrency limit |
| Target resolves to `10.0.0.5` | Fail with `blocked_target`. No connection is made |
| Redirect from public site to `http://169.254.169.254/` | Fail with `blocked_target` on that hop |
| DNS returns one public and one private IP | Fail with `blocked_target` |
| Response body of 50 MB | Read stops at 1 MB. Response still counts |
| 302 loop | Fail with `too_many_redirects` after 5 |
| Self-signed or expired certificate | Fail with `ssl_error` and the OpenSSL message |
| Interval 30 s and verify delay 20 s | Next run is the earlier of the two, so 20 s |
| Month changes at midnight UTC | Partitions for 3 months exist ahead. Insert never fails |
| Missing partition anyway | Insert raises, job fails loudly in Mission Control. The daily job and the migration make this unlikely |
| Bug in a checker | Job fails, visible in `/admin/jobs`. No silent `rescue => e` |

## Security

- SSRF: `TargetGuard` on every hop, IP pinning with `ipaddr=`, block list from spec 004. Covered by tests.
- No user input reaches SQL strings. Claim SQL uses bound values. Partition names come from dates.
- `/admin/jobs` requires an `AdminUser` session.
- Response bodies are not stored in this spec.
- `ALLOW_PRIVATE_TARGETS` must be unset or `false` in production. Add a boot check in
  `config/initializers/allow_private_targets.rb` that raises if it is `true` in production.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/monitoring/status_machine_spec.rb` | Every row of the table |
| `spec/models/monitoring/outcome_spec.rb` | Builders and defaults |
| `spec/models/monitoring/transition_spec.rb` | `changed?`, `went_down?`, `recovered?` |
| `spec/services/monitoring/claim_due_checks_spec.rb` | Claims due active checks only, moves `next_check_at`, respects `limit`, skips paused and maintenance |
| `spec/services/monitoring/target_guard_spec.rb` | IP literal, DNS stubbed to public, private, mixed, empty, env override |
| `spec/services/monitoring/http/client_spec.rb` | With WebMock: 200, 500, redirect chain, redirect to blocked IP, too many redirects, timeout, refused, SSL error, body cap, `ipaddr` set |
| `spec/services/monitoring/checkers/http_checker_spec.rb` | Each error maps to its code, 2xx and 3xx pass, 4xx and 5xx fail |
| `spec/services/monitoring/apply_result_spec.rb` | Writes result, stats and status. Verify reschedule. Paused check writes nothing. Transition values, including `first_failure_at` on recovery |
| `spec/services/monitoring/record_stats_spec.rb` | Insert then increment, min and max, null response times |
| `spec/services/monitoring/run_check_spec.rb` | Calls checker and `ApplyResult`, broadcasts only on change, calls hooks |
| `spec/services/monitoring/create_result_partitions_spec.rb` | Creates missing months, safe to run twice |
| `spec/jobs/monitoring/schedule_due_checks_job_spec.rb` | Enqueues one `RunCheckJob` per due check, batches |
| `spec/jobs/monitoring/run_check_job_spec.rb` | Skips paused, discards missing check, calls `RunCheck` |
| `spec/requests/admin/jobs_spec.rb` | `/admin/jobs` redirects without admin login, 200 with it |
| `spec/system/live_status_spec.rb` | On `/monitors`, running `RunCheck` for a stubbed down site inside `perform_enqueued_jobs` turns the row to "Verifying" without reload |

DNS in tests: stub `Monitoring::TargetGuard#resolve!` or `Resolv::DNS` in a shared helper `spec/support/dns_helpers.rb`. No real DNS.

## Done when

- [x] Every task below is complete.
- [x] `bin/dev` runs web, CSS and jobs. A new monitor turns "Up" within one interval in development.
- [x] Stopping the target (for example a local server with `ALLOW_PRIVATE_TARGETS=true`) shows "Verifying", then "Down", then "Up" again after restart, live in the list.
- [x] `db/structure.sql` contains the partitioned `check_results` with 3 partitions.
- [x] `/admin/jobs` works behind admin login.
- [x] All tests listed above exist and pass. No test touches the real network.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.
- [x] `docs/architecture.md` "Request flow" updated with the real class names from this spec.

## Tasks

1. Check `pg_dump --version` is 17 or newer. Stop and ask the user if not.
2. Database config changes, adapters, cable, `Procfile.dev`. Run `bin/rails db:prepare`. Confirm `structure.sql`.
3. Add `webmock`, `mission_control-jobs`. Mount and secure `/admin/jobs`, with request spec.
4. `Outcome`, `Transition`, `ErrorCodes`, `StatusMachine`, with specs.
5. Migrations for `check_results` and stats tables. Models.
6. `CreateResultPartitions` and its job, with specs.
7. `TargetGuard`, `Http::Client`, with specs. Boot check initializer.
8. `Checkers`, `HttpChecker`, with specs.
9. `RecordStats`, `ApplyResult`, with specs.
10. `BroadcastCheck`, `Hooks`, `RunCheck`, with specs. Row partial, live list, "Last checked" column.
11. `ClaimDueChecks`, `ScheduleDueChecksJob`, `RunCheckJob`, `recurring.yml`, `queue.yml`, with specs.
12. Development seeds. System spec. Manual run with `bin/dev`.
13. Update `docs/architecture.md` "Request flow" with the class names from this spec.

## Open questions

None.

## Implementation notes

- **Versions:** solid_queue 1.7.2 (`limits_concurrency ... on_conflict: :discard`), mission_control-jobs 1.3.1,
  webmock 4.4.0, turbo-rails 2.0.23, PostgreSQL 17.12 server and client.
- **Mission Control:** basic auth is turned off with the module setter `MissionControl::Jobs.http_basic_auth_enabled = false`
  in `config/initializers/mission_control.rb`. The engine copies its config in `before_initialize`, so
  `config.mission_control.jobs.*` in an initializer is too late. The request spec stubs
  `MissionControl::Jobs::ApplicationController#process_action`, because the dashboard does not support the `:test` adapter.
  Real `/admin/jobs` was checked by hand with Solid Queue.
- **`db/structure.sql`:** PostgreSQL 17.12 dumps `ALTER COLUMN ... SET (pg_attver=...)` lines. They load cleanly:
  the file was loaded into an empty database in a rolled-back transaction and gave 3 partitions.
- **`RecordStats`:** the upsert SQL is two fixed constants, one per table. PostgreSQL needs the existing row's columns
  qualified with the table name inside `ON CONFLICT DO UPDATE`, and fixed strings keep Brakeman clean.
- **Brakeman:** `config/brakeman.ignore` holds one entry with a note: the partition DDL in `CreateResultPartitions`.
  DDL cannot bind identifiers. The name and bounds come from a computed `Date` and are quoted.
- **`Http::Client`:** `Net::HTTP.new(host, port, nil)` turns off proxies from `ENV`, which would bypass IP pinning.
  WebMock reports `Errno::EHOSTUNREACH` as "No route to host".
- **Broadcast:** `broadcast_replace_later_to` enqueues `Turbo::Streams::ActionBroadcastJob`.
- **Monitors list:** `Ui::TableComponent` also takes whole `<tr>` rows as block content, so each row can carry `dom_id`
  and be replaced by Turbo Streams. Request specs count rows by `<tr id="check_`.
- **DNS in tests:** `spec/support/dns_helpers.rb` replaces `Resolv::DNS.open` before every example with an empty table.
  `stub_dns("host" => "ip")` answers lookups.
- **Dev seeds:** `db/seeds/development/checks.rb` adds 3 monitors to the demo account. `.env` needs `DEMO_USER_EMAIL`
  and `DEMO_USER_PASSWORD` (from `.env.example`).
- **Manual run:** with `ALLOW_PRIVATE_TARGETS=true` and a local server on port 8099, the check went up, then verifying
  and down after the server stopped, then up after it restarted. `httpbin.org/status/503` went down after the 20 second re-check.
