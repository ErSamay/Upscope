# 024: Maintenance windows

| | |
|---|---|
| **Status** | Done |
| **Phase** | 5 |
| **Depends on** | 023 |
| **Domain** | Maintenance |

## Goal

A user plans maintenance (once, daily, weekly or monthly) for some or all monitors. During a window those
monitors are not checked, raise no incidents or alerts, and their time is left out of uptime. Status pages
show "Under maintenance" and list upcoming windows.

## Out of scope

- Emailing status page subscribers about maintenance. Not in v1.
- Ending a window early from the UI with a button. Disabling the window has the same effect.
- Cron-style custom schedules. Not in v1.

## User flow

1. Sidebar "Maintenance". Empty state: "Plan downtime without false alarms" and "New maintenance window".
2. Form: Name, Repeat (Once, Daily, Weekly, Monthly), Start date and time, Duration, Days of the week (weekly), Day of the month (monthly), Time zone, Monitors ("All monitors" toggle, or a picker), Enabled.
3. Save. The list shows "Next: Sun, Dec 13, 02:00 to 04:00 IST" and a state badge.
4. At the start time, the chosen monitors show a blue "Maintenance" dot. Status pages show "Under maintenance".
5. At the end, monitors go to "Not checked yet" and run within seconds.

## Pages and UI

### Routes

`resources :maintenance_windows, path: "maintenance", except: :show`.

Navigation: `Item.new(key: :maintenance, label_key: "dashboard.nav.maintenance", icon: "wrench-screwdriver", path_helper: :maintenance_windows_path)`, after Status pages. Copy icon `wrench-screwdriver`.

### List

Table: name, schedule summary ("Every Sunday, 02:00 for 2 h, Asia/Kolkata"), monitors ("All" or count), next occurrence (or "Active now until 04:00", or "Ended"), state badge (Active now, Scheduled, Disabled, Ended). Row menu: Edit, Delete.

### Form

| Field | Rules |
|---|---|
| Name | Required, max 100 |
| Repeat (`kind`) | `once`, `daily`, `weekly`, `monthly` |
| Start (`starts_on` date and `start_time`) | Required. For `once`, the full start. For recurring, the first day it applies and the daily start time |
| Duration (`duration_minutes`) | 5 to 1440 (once: up to 10080, 7 days) |
| Days of the week (`weekdays`) | Weekly only. At least one. Integers 0 (Sunday) to 6 |
| Day of the month (`day_of_month`) | Monthly only. 1 to 31. A month without that day uses its last day |
| End date (`ends_on`) | Optional, recurring only, on or after `starts_on` |
| Time zone | IANA name, default the account's |
| All monitors (`applies_to_all`) | Boolean. Off shows the monitor picker (reuse the spec 021 picker component) |
| Enabled | Boolean, default on |

Stimulus `maintenance--kind-fields` shows only the fields of the chosen kind.

### Monitor UI

- `Ui::StatusDotComponent` already has `maintenance` (spec 001). Label "Maintenance".
- Monitor detail: banner "In maintenance window '{name}' until {time}" when active, with a link to the window.
- Monitors list status filter adds "Maintenance".

### Status pages (spec 021 changes)

- `StatusPages::OverallStatus`: if no active monitor is `down` or `verifying` and at least one is `maintenance`: banner "Under maintenance" (info color).
- `StatusPages::ServiceStatus`: `maintenance` shows "Maintenance".
- New section "Scheduled maintenance": occurrences in the next 7 days of enabled windows that cover at least one monitor on the page, with name, start and end in the account timezone. Hidden when empty.

### Copy

`config/locales/en/maintenance.en.yml`.

## Data

### Tables

`maintenance_windows`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | bigint | no | | PK |
| `account_id` | bigint | no | | FK, cascade |
| `name` | string | no | | |
| `kind` | string | no | | Enum `once`, `daily`, `weekly`, `monthly` |
| `starts_on` | date | no | | |
| `start_time` | time | no | | Local time in `time_zone` |
| `duration_minutes` | integer | no | | |
| `weekdays` | integer[] | no | `{}` | |
| `day_of_month` | integer | yes | | |
| `ends_on` | date | yes | | |
| `time_zone` | string | no | | IANA |
| `applies_to_all` | boolean | no | `false` | |
| `enabled` | boolean | no | `true` | |
| `created_at`, `updated_at` | timestamptz | no | | |

`maintenance_window_checks`: `maintenance_window_id` (FK cascade), `check_id` (FK cascade, indexed), unique pair.

`check_maintenances` (actual periods, for uptime exclusion and history; like `check_pauses` in spec 009):
`check_id` (FK cascade), `maintenance_window_id` (FK, `on_delete: :nullify`), `started_at`, `ended_at` (null while active).
Unique partial index: one open row per check. Index (`check_id`, `started_at`).

`incidents.resolution` enum adds `maintenance` (string enum, no migration).

### Models

- `MaintenanceWindow`: validations above, `TimezoneValidator`, `has_many :maintenance_window_checks`, `has_many :checks, through:`. `covered_checks` returns `account.checks` when `applies_to_all`, else `checks`.
- `CheckMaintenance`: scopes `open`, `overlapping(range)`.

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Maintenance::Schedule` | `app/models/maintenance/schedule.rb` | Pure. From a window: `occurrence_at(time)` returns the `Range` covering `time` or `nil`; `next_occurrences(from:, count:)` |
| `Maintenance::ApplyWindowsJob` | `app/jobs/maintenance/apply_windows_job.rb` | Every minute: start and end maintenance on checks |
| `Maintenance::StartForCheck` | `app/services/maintenance/start_for_check.rb` | Move one check into maintenance |
| `Maintenance::EndForCheck` | `app/services/maintenance/end_for_check.rb` | Move one check out |

### `Maintenance::Schedule`

All math in the window's time zone with `ActiveSupport::TimeZone[time_zone]`:

1. Candidate start days: for `time`, check the local dates `time - duration` to `time` (an occurrence can start the day before and run past midnight).
2. A date qualifies when: on or after `starts_on`, on or before `ends_on` (if set), and matches the kind:
   `once` (date equals `starts_on`), `daily` (any), `weekly` (`date.wday` in `weekdays`), `monthly` (`date.day == [day_of_month, date.end_of_month.day].min`).
3. Start = `zone.local(date.year, date.month, date.day, start_time.hour, start_time.min)`. End = start + duration.
4. Covering when start <= time < end.

DST: `zone.local` resolves non-existent local times forward and ambiguous ones to the first occurrence (ActiveSupport behavior). Tests cover both transitions.

### `Maintenance::ApplyWindowsJob` (recurring `every minute`, `maintenance` queue)

1. `should_be_in = { check_id => window_id }` for all enabled windows covering `now` (load windows per account in batches; checks via `covered_checks`). Paused checks are skipped: pause wins.
2. Checks in `should_be_in` and not `maintenance`: `StartForCheck`.
3. Checks with status `maintenance` and not in `should_be_in`: `EndForCheck`.

### `StartForCheck`

In a transaction with `check.lock!`: skip if `paused`. Set `status = maintenance`, `status_changed_at`, reset failure columns. Open a `CheckMaintenance`.
After commit: resolve an open incident with `resolution: :maintenance` (no up alert, same rule as pause in spec 009), broadcast.

### `EndForCheck`

In a transaction: set `status = pending`, `next_check_at = now`. Close the `CheckMaintenance`. After commit: broadcast.

### Uptime

`Monitoring::UptimeCalculator#exclusions` adds `check_maintenances` intervals (preloaded like pauses in `BulkUptime` and `BulkDailyUptimeQuery`).

### Pause and resume interplay

- `Monitoring::PauseCheck` on a check in maintenance: closes its `CheckMaintenance`, then pauses.
- `Monitoring::ResumeCheck`: back to `pending`; the next job run puts it into maintenance again if a window is active.

## Edge cases

| Case | Expected behavior |
|---|---|
| Weekly window Sunday 23:00 for 3 h | Covers Monday 01:30 (start day is Sunday) |
| Monthly on day 31 in February | Runs on Feb 28 (or 29) |
| Window starts during a spring-forward gap | Starts at the first valid time after the gap |
| Two windows overlap on one check | Check stays in maintenance until neither covers it |
| Window deleted while active | Next job run ends maintenance for its checks |
| Window disabled while active | Same |
| Monitor down when maintenance starts | Incident resolved as maintenance, no up alert |
| Check paused before window | Stays paused |
| `applies_to_all` and a monitor created during the window | Joins at the next minute |

## Security

- Account scoping on windows and their checks. Check ids filtered to the account.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/maintenance/schedule_spec.rb` | Each kind, overnight, end date, monthly last day, both DST transitions, `next_occurrences` |
| `spec/models/maintenance_window_spec.rb` | Validations per kind, `covered_checks` |
| `spec/jobs/maintenance/apply_windows_job_spec.rb` | Start, end, overlap, pause wins, deleted window |
| `spec/services/maintenance/start_for_check_spec.rb`, `end_for_check_spec.rb` | Status, rows, incident resolution, no up alert |
| `spec/services/monitoring/uptime_calculator_spec.rb` | Extend: maintenance excluded |
| `spec/models/status_pages/overall_status_spec.rb` | Extend: maintenance banner |
| `spec/requests/dashboard/maintenance_windows_spec.rb` | CRUD, other account 404, foreign check ids rejected |
| `spec/system/maintenance_windows_spec.rb` | Create weekly window, fields switch by kind, list shows next occurrence |

## Done when

- [x] Every task below is complete.
- [x] A window starting in 2 minutes moves monitors into maintenance and back, in development.
- [x] Uptime excludes maintenance. Status pages show the banner and upcoming windows.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. Migrations and models, with specs.
2. `Maintenance::Schedule`, with specs.
3. `StartForCheck`, `EndForCheck`, `ApplyWindowsJob`, `recurring.yml`. Pause interplay. Specs.
4. Uptime exclusions in calculator and bulk queries. Specs.
5. Dashboard CRUD, form, navigation. Request specs.
6. Monitor UI changes and status page changes. Specs.
7. System spec.

## Open questions

None.

## Implementation notes

- Migrations `20261210200611` (windows), `200612` (window checks), `200613` (check maintenances, one open row per check).
- Uptime: `Checks::ExcludedPeriodsQuery` loads paused and maintenance periods in **one** `UNION ALL` query, so
  `UptimeCalculator` and `BulkUptime` keep their query counts. The calculator keyword is now `excluded:` (was `pauses:`).
- `Maintenance::Schedule#next_occurrences` takes an extra `starting_before:` limit (used for the 7 day list), and looks
  at most 800 days ahead.
- Saving or deleting a window enqueues `Maintenance::ApplyWindowsJob` at once, so the change shows without waiting
  for the next minute.
- Ending maintenance makes a heartbeat wait for its next ping (as resume does in spec 014); other kinds are due now.
- Starting maintenance on a down monitor resolves its incident as `maintenance`. Status page subscribers who got the
  down email get the up email, the same "any resolution" rule as pause (spec 023).
- The monitor picker of spec 021 is reused as is (`status-pages--monitor-picker`); its JS now skips the display name
  and position fields when a row has none.
- Maintenance windows are managed by owners, admins and members, like monitors.
- The `wrench-screwdriver` icon is the Heroicons outline icon (MIT), like the other icons.
- Verified in development: a running window put "Local test" into maintenance (incident resolved as maintenance,
  banner on the monitor, "Maintenance" badge and "Scheduled maintenance" on the status page), and disabling it brought
  the monitor back to pending and due.
