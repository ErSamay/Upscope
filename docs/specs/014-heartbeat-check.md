# 014: Heartbeat check

| | |
|---|---|
| **Status** | Done |
| **Phase** | 2 |
| **Depends on** | 013 |
| **Domain** | Monitoring |

## Goal

A user can watch cron jobs, backups and workers that cannot be reached from outside.
Upscope gives a secret URL. The job calls it on every run. If no call arrives within the
interval plus a grace period, the monitor goes down. A new call brings it back up.

## How it fits the engine

Heartbeats reuse the scheduler of spec 005 with no special loop:

- Each ping stores a passed result and pushes `next_check_at` to `now + interval + grace`.
- If pings keep coming, `next_check_at` is always in the future, so the scheduler never claims the check.
- If pings stop, the scheduler claims it when `next_check_at` passes. `HeartbeatChecker` returns a failure
  ("No heartbeat received"). The status machine re-checks after 20 seconds (a late ping in between saves it), then goes down.
- A ping while down is a passed result through `ApplyResult`, so the incident resolves and the up alert goes out.

## Out of scope

- Reporting job duration (start and end pings). Not in v1.
- Sending a failure on purpose from the job (`/fail` endpoint). Not in v1.
- Payload or log upload. Not in v1.

## User flow

1. "New monitor", picks "Heartbeat". Form: friendly name (required, no target), interval ("Expected every"), grace period, notify.
2. Saves. The detail page shows the heartbeat URL with a copy button and examples:
   `curl -fsS https://APP_HOST/hb/TOKEN` and a cron line.
3. Until the first ping, status is "Not checked yet" and stays so (the scheduler does not run a pending heartbeat; see Scheduling).
4. The job pings. Status "Up". Pings stop: "Verifying", then "Down", incident, alert.
5. "Regenerate URL" on the edit page makes a new token. The old URL stops working at once.

## Pages and UI

### Routes

In `config/routes/webhooks.rb` (no login, outside the dashboard):

```ruby
match "/hb/:token", to: "webhooks/heartbeats#create", via: %i[get post head], as: :heartbeat,
      constraints: { token: /[A-Za-z0-9_-]{24,64}/ }
```

| Method | Path | Controller#action | Result |
|---|---|---|---|
| GET, POST, HEAD | `/hb/:token` | `Webhooks::HeartbeatsController#create` | `200 OK` with body `OK` (HEAD: no body) |
| POST | `/monitors/:check_id/heartbeat_token` | `Dashboard::Checks::HeartbeatTokensController#create` | Regenerate, redirect to edit |

`GET` routing to `create` breaks the 7-action rule's spirit only in name: cron tools often can only do GET. Note this in the controller comment.

### Type registry line

`key: "heartbeat"`, icon `heart`, settings `Check::Settings::Heartbeat`, checker `Monitoring::Checkers::HeartbeatChecker`, `target_kind: :none`.
Label "Heartbeat". Description "Get alerted when a cron job or worker stops checking in." Copy icons `heart`, `clipboard`.

### Form

- `target_kind: :none` hides the target field. Friendly name becomes required on the form (no URL to default from).
- "Check interval" label becomes "Expected every" for this type.
- `settings/_heartbeat.html.erb`: Grace period (`settings.grace_seconds`), select: 1, 5, 10, 15, 30 minutes, 1 hour. Default 5 minutes. Hint "Extra time before Upscope calls it down, for jobs that run late."
- Timeout field hidden (not used).
- Edit page, card "Heartbeat URL": the URL in a read-only input, copy button (Stimulus `ui--clipboard`), and "Regenerate URL" (danger ghost, confirm modal "The old URL will stop working at once.").

### Detail page

Card "Heartbeat URL" (same as edit, without regenerate), plus a code block:

```
# Call this at the end of your job
curl -fsS --retry 3 https://APP_HOST/hb/TOKEN

# Cron example: every 5 minutes
*/5 * * * * /path/to/job.sh && curl -fsS --retry 3 https://APP_HOST/hb/TOKEN
```

"Last check" in the header shows the last ping time for this type ("Last ping 2 min ago").
The response time chart is hidden for heartbeats (no response time).

## Data

### Migrations

1. `AddHeartbeatTokenToChecks`: `add_column :checks, :heartbeat_token, :string` (nullable, safe).
2. `AddIndexOnChecksHeartbeatToken`: unique index on `heartbeat_token` `WHERE heartbeat_token IS NOT NULL`,
   `algorithm: :concurrently`, `disable_ddl_transaction!`.
3. `ChangeChecksTargetNull`: `change_column_null :checks, :target, true`. Allowed by `strong_migrations` (making a column nullable is safe).
   `Check` validates `target` presence for `:url` and `:host` kinds only.

### Settings

| Class | File | Attributes | Validations |
|---|---|---|---|
| `Check::Settings::Heartbeat` | `app/models/check/settings/heartbeat.rb` | `grace_seconds` (integer, default 300) | In `[60, 300, 600, 900, 1800, 3600]` |

### `Check` additions

- `has_secure_token :heartbeat_token, length: 32` is **not** used (it would add tokens to every kind). Instead,
  `Monitoring::CreateCheck` sets `heartbeat_token = SecureRandom.urlsafe_base64(24)` for heartbeat checks only (32 chars).
- `heartbeat_url` returns `Rails.application.routes.url_helpers.heartbeat_url(token: heartbeat_token, host: ENV.fetch("APP_HOST", "localhost:3000"))`.

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Webhooks::HeartbeatsController` | `app/controllers/webhooks/heartbeats_controller.rb` | Public ping endpoint |
| `Monitoring::RecordHeartbeat` | `app/services/monitoring/record_heartbeat.rb` | Store the ping as a passed result and move `next_check_at` |
| `Monitoring::Checkers::HeartbeatChecker` | `app/services/monitoring/checkers/heartbeat_checker.rb` | Always returns fail `no_heartbeat` (it only runs when overdue) |
| `Dashboard::Checks::HeartbeatTokensController` | `app/controllers/dashboard/checks/heartbeat_tokens_controller.rb` | Regenerate token |

### `Webhooks::HeartbeatsController#create`

- Inherits `ActionController::API` (no session, no CSRF, no cookies).
- `rate_limit to: 30, within: 1.minute, by: -> { params[:token] }, store: RATE_LIMIT_STORE, with: -> { head :too_many_requests }`.
- Finds `Check.heartbeat.find_by(heartbeat_token: params[:token])`. Not found: `head :not_found`.
- Paused or maintenance: `200 OK` but nothing is recorded (the job must not fail because a monitor is paused).
- Else `Monitoring::RecordHeartbeat.new(check).call`, then `render plain: "OK"`.
- Response time target: under 50 ms. No mail, no broadcast inline. Broadcasts and alerts happen after commit through the normal `RunCheck` path pieces (see below).

### `Monitoring::RecordHeartbeat#call`

1. `outcome = Outcome.pass(response_time_ms: nil, details: { source_ip: request IP passed in })`.
2. `transition = Monitoring::ApplyResult.new(check, outcome, Time.current).call`.
3. Update `next_check_at = now + interval_seconds + grace_seconds` (inside `ApplyResult`'s transaction: add an optional
   `next_check_at:` argument to `ApplyResult` that overrides the normal value).
4. After commit, same as `RunCheck` steps 5 and 6: broadcast if changed, `Monitoring::Hooks.after_transition`.
   Extract those two steps from `RunCheck` into `Monitoring::AfterResult` so both callers share them.

### Scheduling rules

- `Monitoring::CreateCheck` sets `next_check_at = nil` for heartbeat checks. A pending heartbeat is never claimed (`next_check_at <= now` is false for `NULL`), so it waits for its first ping instead of going down at once.
- Resume (spec 009) for a heartbeat also sets `next_check_at = nil` and status `pending`.
- `HeartbeatChecker` result goes through `ApplyResult` as usual. The `verify` re-check after 20 seconds runs the checker again; if a ping arrived meanwhile, `next_check_at` moved forward and the check is not claimed, so the verify run never happens. That is correct.

### Regenerate

`HeartbeatTokensController#create`: authorize `update?`, set a new token, save, redirect to edit with notice "New heartbeat URL created. Update your jobs."

Add `no_heartbeat` ("No heartbeat received") to `Monitoring::ErrorCodes`. The incident details for it show "Expected every {interval} plus {grace} grace".

## Edge cases

| Case | Expected behavior |
|---|---|
| Unknown token | 404, nothing written |
| Token of a non-heartbeat check | Impossible (only heartbeats have tokens), still filtered by `heartbeat` scope |
| 100 pings per minute from a broken loop | Rate limited after 30, `429` |
| Ping during "Verifying" | Back to Up, no incident |
| Ping while Down | Incident resolves, up alert |
| Monitor deleted | Its URL returns 404 |
| `HEAD` request | 200, empty body, recorded |
| Paused monitor | 200 OK, not recorded |

## Security

- Tokens are 32 random URL-safe characters (192 bits). The route constraint rejects other shapes before hitting the database.
- The endpoint needs no login and reveals nothing: 404 or OK.
- Rate limited by token.
- Regenerating invalidates the old token at once.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/check/settings/heartbeat_spec.rb` | Grace values |
| `spec/models/check_spec.rb` | Extend: target optional for heartbeat, required for others, name required for heartbeat |
| `spec/services/monitoring/record_heartbeat_spec.rb` | Result stored, `next_check_at` moved, transitions from pending, verifying and down |
| `spec/services/monitoring/checkers/heartbeat_checker_spec.rb` | Returns `no_heartbeat` |
| `spec/services/monitoring/claim_due_checks_spec.rb` | Extend: pending heartbeat with `NULL` `next_check_at` never claimed |
| `spec/requests/webhooks/heartbeats_spec.rb` | GET, POST, HEAD ok. Unknown 404. Bad token shape 404 by routing. Paused 200 not recorded. Rate limit 429 |
| `spec/requests/dashboard/checks/heartbeat_tokens_spec.rb` | Regenerate, old token 404 after, other account 404 |
| `spec/system/heartbeat_check_spec.rb` | Create heartbeat, copy URL shown, call the URL in the test, status becomes Up |

## Done when

- [x] Every task below is complete.
- [x] In development, `curl` to the heartbeat URL turns the monitor Up, and stopping turns it Down after interval plus grace plus about 20 seconds.
- [x] All earlier engine tests still pass after extracting `Monitoring::AfterResult`.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. Migrations. `target` validation by kind. Settings class.
2. Extract `Monitoring::AfterResult`. Add the `next_check_at:` option to `ApplyResult`. Engine specs green.
3. `RecordHeartbeat`, `HeartbeatChecker`, registry line, error code, `CreateCheck` and `ResumeCheck` scheduling rules. Specs.
4. Webhook route and controller with rate limit. Request spec.
5. Form, edit card, detail card, `ui--clipboard`, regenerate controller. Request and system specs.

## Open questions

None.

## Implementation notes

- **Extra migration:** `AddNullSafeSearchIndexToChecks`. The list search (spec 009) used `lower(name) || ' ' || lower(target)`,
  which is NULL when `target` is NULL, so heartbeats could not be found by name. The search now uses `coalesce(target, '')`
  with a new index `index_checks_on_search_null_safe` (EXPLAIN confirmed it is used). The old `index_checks_on_search` is no
  longer used. Agents may not drop indexes (AGENTS.md), so dropping it is left to the user (pending decision D26).
- **Migration timestamps:** files dated tomorrow were refused by Rails (`InvalidMigrationTimestampError`) and renamed to today.
- **Heartbeat URL** uses the mailer `default_url_options` (host, port, and `https` in production) instead of
  `ENV.fetch("APP_HOST", "localhost:3000")`, so links match the emails in every environment.
- **Last ping:** for a heartbeat, a failed (overdue) run does not move `last_checked_at`, so "Last ping 2 min ago" stays true.
- **Target:** a heartbeat drops any submitted target before validation, and that runs before the default name, so a
  heartbeat is never named after a submitted URL (a model spec caught this order bug).
- **Timeout rule** (`timeout < interval`) is skipped for heartbeats: the timeout field is hidden and unused.
- **Test note:** a request spec that does a 404 and then another request in the same example loses the session, so the
  two not-found cases are separate examples.
- **Manual run in development** (dev server and `bin/jobs`, interval 30 s, grace 1 min): `curl` turned the monitor Up at once
  with the next deadline 90 s later; it went Verifying at about 99 s and Down at about 121 s with an incident; a second
  `curl` brought it Up and resolved the incident ("Expected every 30 seconds plus 1 minute grace").
  The monitor "tmp heartbeat (spec 014)" was left paused in the development database.
