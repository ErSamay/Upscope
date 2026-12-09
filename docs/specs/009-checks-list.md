# 009: Checks list: search, filters, pause and resume, bulk actions

| | |
|---|---|
| **Status** | Done |
| **Phase** | 1 |
| **Depends on** | 008 |
| **Domain** | Monitoring |

## Goal

The monitors list becomes the main working screen: search, filter by status and type, sort,
see 24h uptime and response time per row, pause and resume one monitor or many, and delete many at once.
Paused time is stored, so uptime ignores it (spec 000 §8).

## Out of scope

- Live status of rows. Already done in spec 005.
- Groups and tags filters. Spec 025.
- Maintenance status. Spec 024.
- Export and import. Not in v1.
- Edit many monitors at once (change interval for all). Not in v1.

## User flow

### Search and filter

1. On `/monitors`, the user types "api" in the search box. After a short pause the list shows only monitors whose name or URL contains "api".
2. Opens the "Status" filter, picks "Down". The list shows down monitors matching "api".
3. Sorts by "Status". Down monitors come first.
4. The URL holds the state (`?q=api&status=down&sort=status`), so reload and back button keep it.

### Pause and resume one

1. Clicks the row `⋯` menu, then "Pause". The row shows a grey "Paused" dot.
2. If the monitor was down, its incident resolves with "Monitor was paused", and no "up" email is sent.
3. Later clicks `⋯`, "Resume". Status "Not checked yet". It runs within a few seconds.

The detail page (spec 008) gets a "Pause" or "Resume" button in its header too.

### Bulk

1. Ticks the checkbox on three rows. A bar appears: "3 selected", buttons "Pause", "Resume", "Delete".
2. Clicks "Pause". All three pause. Notice "3 monitors paused."
3. Ticks the header checkbox to select all rows on the page.
4. Clicks "Delete". A modal confirms "Delete 25 monitors? This cannot be undone." Clicks "Delete".

## Pages and UI

### Routes

```ruby
resources :checks, path: "monitors" do
  resource :pause, only: %i[create destroy], module: :checks
end

namespace :checks, path: "monitors" do
  resource :bulk_pause, only: %i[create destroy]
  resource :bulk_deletion, only: :create
end
```

Declare the `namespace :checks` block **before** `resources :checks`, so `/monitors/bulk_pause` is not read as a monitor id.

| Method | Path | Controller#action | Page or result |
|---|---|---|---|
| GET | `/monitors` | `Dashboard::ChecksController#index` | List. Params: `q`, `status`, `kind`, `sort`, `page` |
| POST | `/monitors/:check_id/pause` | `Dashboard::Checks::PausesController#create` | Pause one |
| DELETE | `/monitors/:check_id/pause` | `Dashboard::Checks::PausesController#destroy` | Resume one |
| POST | `/monitors/bulk_pause` | `Dashboard::Checks::BulkPausesController#create` | Pause many. Param `check_ids[]` |
| DELETE | `/monitors/bulk_pause` | `Dashboard::Checks::BulkPausesController#destroy` | Resume many |
| POST | `/monitors/bulk_deletion` | `Dashboard::Checks::BulkDeletionsController#create` | Delete many |

All redirect (303) back to the list, keeping the filter query string (`params[:return_to]` must be a relative path starting with `/monitors`, else ignored).

### Toolbar (above the table)

| Control | Detail |
|---|---|
| Search | Text input `q`, placeholder "Search by name or URL". Stimulus `ui--auto-submit` submits the form 300 ms after typing stops. The form is GET and targets the list frame |
| Status filter | Select: All statuses, Up, Down, Verifying, Paused, Not checked yet |
| Type filter | Select: All types, HTTP. Later specs add types to the list automatically from `Check.kinds` |
| Sort | Select: Name (A to Z), Status (down first), Last checked (newest first), Created (newest first) |
| Clear | Ghost link "Clear filters", shown only when a filter is set |

- The table and pagination sit in `<turbo-frame id="checks_list" data-turbo-action="advance">`, so filters update the URL without a full reload.
- Status sort order: `down`, `verifying`, `pending`, `up`, `paused`, `maintenance`, then name.
- "No results" state (filters set, nothing found): title "No monitors match", action "Clear filters". The spec 004 empty state stays for an account with no monitors.

### Table changes

| Column | Content |
|---|---|
| (checkbox) | `check_ids[]` value `check.id`, Stimulus target |
| Status | Unchanged |
| Name | Unchanged, links to detail |
| Type | Unchanged |
| Uptime 24h | `Monitoring::UptimeFormat` with color thresholds of spec 008 |
| Response | `last_response_time_ms` as "182 ms" or "1.2 s". "-" when nil |
| Interval | Unchanged |
| Last checked | Unchanged |
| (menu) | `Ui::DropdownComponent`: "Open", "Edit", "Pause" or "Resume", "Delete" (danger, opens the spec 004 delete modal) |

- The 24h uptime for all rows on the page comes from **one** incidents query and one pauses query (see Backend).
- The row partial stays the broadcast target of spec 005. The partial must render without the page's uptime data:
  when the broadcast renders a row, it computes that one row's uptime itself (one check, cheap).

### Bulk bar

- Stimulus `checks--bulk-select` in `app/javascript/controllers/checks/bulk_select_controller.js`:
  header checkbox selects or clears all on the page; shows the bar when 1 or more are selected; shows the count;
  copies selected ids into the hidden fields of the three bulk forms.
- The bar is sticky at the bottom of the viewport, `bg-surface-raised`, with "{n} selected", "Pause", "Resume", "Delete", "Clear selection".
- "Delete" opens a modal with the count before submitting.
- Selection resets after a filter change (the frame reloads).
- Maximum 100 ids per request. The page size is 25, so the UI never reaches it; the server enforces it anyway.

### Detail page header (spec 008)

Add before "Edit": "Pause" (secondary, icon `pause`) or "Resume" (primary, icon `play`), as `button_to` to the pause route.
Copy icons `pause`, `play`, `magnifying-glass`.

### Copy

`config/locales/en/checks.en.yml`: toolbar labels, sort names, bulk bar texts,
"Monitor paused.", "Monitor resumed.", "%{count} monitors paused." (with `one:` and `other:` plural forms),
"%{count} monitors resumed.", "%{count} monitors deleted.", "Delete %{count} monitors? This cannot be undone.",
"Too many monitors selected. The limit is 100."

## Data

### Tables

`check_pauses`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | bigint | no | | PK |
| `check_id` | bigint | no | | FK, `on_delete: :cascade` |
| `started_at` | timestamptz | no | | |
| `ended_at` | timestamptz | yes | | Null while paused |
| `created_at`, `updated_at` | timestamptz | no | | |

Indexes:

- Unique `index_check_pauses_one_open_per_check` on (`check_id`) `WHERE ended_at IS NULL`.
- (`check_id`, `started_at`).

Search index:

- Migration `EnablePgTrgm`: `enable_extension "pg_trgm"`.
- Migration `AddSearchIndexToChecks`: GIN index on `(lower(name) || ' ' || lower(target)) gin_trgm_ops`, created with
  `algorithm: :concurrently` and `disable_ddl_transaction!` (`checks` is an existing table; `strong_migrations` requires this).

### Models

| Model | File | Notes |
|---|---|---|
| `CheckPause` | `app/models/check_pause.rb` | `belongs_to :check`. Scopes `open`, `overlapping(range)` (same rule as incidents) |

`Check`: `has_many :pauses, class_name: "CheckPause"`.

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Checks::FilterQuery` | `app/queries/checks/filter_query.rb` | Applies `q`, `status`, `kind`, `sort` to a scope. Ignores unknown values |
| `Monitoring::PauseCheck` | `app/services/monitoring/pause_check.rb` | Pause one check |
| `Monitoring::ResumeCheck` | `app/services/monitoring/resume_check.rb` | Resume one check |
| `Monitoring::BulkUptime` | `app/services/monitoring/bulk_uptime.rb` | 24h uptime for many checks with 2 queries |
| `Dashboard::Checks::PausesController` | `app/controllers/dashboard/checks/pauses_controller.rb` | One pause and resume |
| `Dashboard::Checks::BulkPausesController` | `app/controllers/dashboard/checks/bulk_pauses_controller.rb` | Many |
| `Dashboard::Checks::BulkDeletionsController` | `app/controllers/dashboard/checks/bulk_deletions_controller.rb` | Many |
| `Dashboard::Checks::BulkSelection` | `app/controllers/concerns/dashboard/checks/bulk_selection.rb` | Shared: reads `check_ids[]`, enforces the 100 limit, scopes to `policy_scope(Check)` |

### `Checks::FilterQuery`

- `q`: stripped, max 100 chars. `(lower(name) || ' ' || lower(target)) LIKE '%' || lower(?) || '%'` with the value escaped by
  `ActiveRecord::Base.sanitize_sql_like`. Matches the trigram index.
- `status`: one of `Check.statuses.keys`.
- `kind`: one of `Check.kinds.keys`.
- `sort`: `name` (default), `status` (with a `CASE` expression for the order above), `last_checked` (`last_checked_at DESC NULLS LAST`), `created` (`created_at DESC`). Always add `id` as the last tie breaker.

### `Monitoring::PauseCheck#call`

1. In a transaction, `check.lock!`. If already `paused`, return.
2. Set `status = paused`, `status_changed_at = now`, `consecutive_failures = 0`, `first_failure_at = nil`.
3. Create the open `CheckPause` (`started_at = now`).
4. After commit: if an incident is open, `Incidents::ResolveIncident.new(check_id:, at: now, resolution: :paused).call` (no "up" alert, spec 007).
   Then `Monitoring::BroadcastCheck`.

### `Monitoring::ResumeCheck#call`

1. In a transaction, `check.lock!`. If not `paused`, return.
2. Set `status = pending`, `status_changed_at = now`, `next_check_at = now`.
3. Close the open `CheckPause` (`ended_at = now`).
4. After commit: `Monitoring::BroadcastCheck`.

Bulk controllers call these services for each selected check. 100 at most, so a loop is fine.

### Uptime exclusions

`Monitoring::UptimeCalculator#exclusions(a, b)` (spec 008) now returns the check's pause intervals overlapping `[a, b)`,
with open pauses ending at `now`. Loaded once per calculator, like incidents.

`Monitoring::BulkUptime#call(checks, range)`: loads incidents and pauses for all `checks` overlapping `range` in two queries,
groups them by `check_id`, and builds each calculator from preloaded data. Add a constructor option
`UptimeCalculator.new(check, now:, incidents: nil, pauses: nil)` so preloaded lists skip the queries.

### Policies

`CheckPolicy`: `pause?` and `resume?` for `owner`, `admin`, `member`. The pause controllers call `authorize check, :pause?`
(or `:resume?`).

## Edge cases

| Case | Expected behavior |
|---|---|
| Pause a check while its run is in progress | `ApplyResult` sees `paused` under the row lock and writes nothing (spec 005) |
| Pause an already paused check | No change, same notice |
| Resume a check that is not paused | No change |
| Pause while down | Incident resolved as `paused`. No up email. Paused time excluded from uptime |
| Bulk with ids from another account | Those ids are ignored. Count in the notice is only real changes |
| Bulk with 101 ids | Nothing changes. Alert "Too many monitors selected." |
| Search with `%` or `_` | Treated as literal characters |
| `sort=drop_table` | Falls back to name |
| `return_to=https://evil.com` | Ignored, back to `/monitors` |
| Uptime 24h for a monitor paused all day | "No data" |

## Security

- All selected ids pass through `policy_scope(Check)`. Foreign ids never load.
- Search value is bound and LIKE-escaped. Sort and filters use allow lists.
- `return_to` accepts only relative paths under `/monitors`.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/check_pause_spec.rb` | One open pause per check, scopes |
| `spec/queries/checks/filter_query_spec.rb` | Each filter, combined filters, LIKE escaping, every sort, bad values ignored |
| `spec/services/monitoring/pause_check_spec.rb` | Status, pause row, resolves incident as paused, no up alert, idempotent |
| `spec/services/monitoring/resume_check_spec.rb` | Status pending, pause closed, `next_check_at` now, idempotent |
| `spec/services/monitoring/uptime_calculator_spec.rb` | Extend: paused time excluded, pause overlapping an incident counted once |
| `spec/services/monitoring/bulk_uptime_spec.rb` | Same numbers as one-by-one, fixed number of queries |
| `spec/requests/dashboard/checks_spec.rb` | Extend: index filters and sort, no N+1 (Bullet raises in test) |
| `spec/requests/dashboard/checks/pauses_spec.rb` | Pause, resume, other account 404, `return_to` rules |
| `spec/requests/dashboard/checks/bulk_pauses_spec.rb` | Many, foreign ids ignored, limit |
| `spec/requests/dashboard/checks/bulk_deletions_spec.rb` | Many, foreign ids ignored, limit |
| `spec/system/checks_list_spec.rb` | Search updates the list and URL, status filter, pause from row menu, bulk pause of 2, bulk delete with modal |

Turn on `Bullet.raise = true` in `config/environments/test.rb` in this spec, if it is not on yet.

## Done when

- [x] Every task below is complete.
- [x] Search, filters and sort work together and live in the URL.
- [x] Pause and resume work from the row menu, the detail page and the bulk bar.
- [x] Uptime excludes paused time.
- [x] The list page runs a fixed number of queries, no matter how many rows (checked by Bullet and a query count test).
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. `check_pauses` migration and model, with spec.
2. `PauseCheck`, `ResumeCheck`, with specs. Calculator exclusions and preload options, `BulkUptime`, with specs.
3. `EnablePgTrgm`, search index migration. `Checks::FilterQuery`, with spec.
4. Index action with filters, toolbar, frame, new columns, row menu. Request spec. Bullet raise.
5. Pause routes and controller, detail page button, icons. Request spec.
6. Bulk routes, concern, controllers. Request specs.
7. `checks--bulk-select` and `ui--auto-submit` controllers, bulk bar, modal.
8. System spec.

## Open questions

None.

## Implementation notes

- **Bug fix in spec 005:** `Monitoring::ClaimDueChecks` used `WHERE id IN (SELECT ... LIMIT ? FOR UPDATE SKIP LOCKED)`.
  After this spec's new index changed the plan, PostgreSQL ran the subquery more than once and claimed more checks than
  the limit (a test caught 2 for `limit: 1`). It now uses `WITH due AS MATERIALIZED (...) UPDATE ... FROM due`, which runs
  the locking subquery exactly once.
- **Namespace clash:** `Dashboard::Checks` (pause and bulk controllers, concerns) shadows the top-level `Checks` module
  inside `Dashboard::ChecksController`. That controller now writes `::Checks::...`. Code in `Dashboard::` must do the same.
- **Pause services** return `true` or `false` (changed or not), so bulk notices count only real changes. Both run their
  broadcast and the paused incident resolve after commit (`ActiveRecord.after_all_transactions_commit`).
  `check_pauses` also has a check constraint `ended_at >= started_at`.
- **Uptime:** `UptimeCalculator` loads pauses with incidents (2 queries) and takes `incidents:` and `pauses:` to skip them.
  `BulkUptime#call` returns `{ check_id => percent }`; `#calculators` gives the calculators.
- **List page:** `ChecksHelper#check_row_uptime` uses the page's uptimes, or computes one row's uptime for a broadcast.
  The row partial takes `return_to`; a broadcast falls back to `/monitors`. Links and forms inside the frame use
  `data-turbo-frame="_top"` so they leave the frame. Each row renders its own delete modal (25 per page at most).
- **`Ui::DropdownItemComponent`** takes `params:` (extra form params) and `data:` (for example to open a modal).
- **Bulk bar** sits inside the list frame, so a filter change resets the selection. The delete modal copy uses a
  `_html` key so the count can be a live span.
- **`return_to`** must parse as a relative path matching `\A/monitors(/|\z)` and not start with `//`.
- **Bullet** raises in test (`config/environments/test.rb`), through its Rack middleware in request and system specs.
  Checked with a real N+1 in the test environment.
- **Queries:** a request spec shows the list runs the same number of queries for 3 and 30 monitors. `EXPLAIN` (seq scans
  off) shows the search uses `index_checks_on_search`.
- **Copy:** a scan of every locale file for duplicate keys found none after merging a second `show:` key added during this spec.
- **Manual run:** on a dev server as the demo user: search, sort, pause from the list (back to the filtered list),
  the paused filter, and resume from the monitor page all worked.
