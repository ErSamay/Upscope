# 010: Dashboard overview

| | |
|---|---|
| **Status** | Done |
| **Phase** | 1 |
| **Depends on** | 009 |
| **Domain** | Monitoring, Incidents |

## Goal

The home page (`/`) answers "is everything fine right now?" in one look: how many monitors are
up, down and paused, what is down right now, how the last 24 hours went, and the latest incidents.
This completes the MVP: sign up, add monitors, get alerts, see status and history.

## Out of scope

- Charts across all monitors. Not in v1.
- Per-group stats. Spec 025.
- Status page and maintenance widgets. Specs 021 and 024 may add cards later.
- Onboarding checklist. Not in v1.

## User flow

1. User logs in and lands on `/`.
2. With no monitors: the empty state from spec 003, now with a "New monitor" button.
3. With monitors: sees four count tiles, a "Down right now" card (or "All monitors are up"), a "Last 24 hours" card and "Latest incidents".
4. A monitor goes down. Within seconds the page updates itself: counts change and the monitor appears in "Down right now".

## Pages and UI

### Routes

No new routes. `Dashboard::HomesController#show` changes.

### Layout

```
Dashboard                                                   [New monitor]

+-----------+  +-----------+  +-----------+  +-----------+
| Up        |  | Down      |  | Paused    |  | Pending   |
| 42        |  | 1         |  | 3         |  | 0         |
+-----------+  +-----------+  +-----------+  +-----------+

+--------------------------------------+  +-------------------------+
| Down right now                       |  | Last 24 hours           |
| [dot] api.example.com   12m   Timeout|  | Overall uptime 99.982%  |
|                                      |  | Incidents        2      |
|                                      |  | Monitors affected 1     |
|                                      |  | Total downtime  14m     |
+--------------------------------------+  +-------------------------+

+------------------------------------------------------------------+
| Latest incidents                                        View all  |
| status | monitor | cause | started | duration                     |
+------------------------------------------------------------------+
```

On small screens the cards stack in this order: tiles (2 by 2), Down right now, Last 24 hours, Latest incidents.

### Status tiles

`Dashboard::StatusTileComponent`, arguments `label:`, `count:`, `tone:`, `href:`.

| Tile | Count of | Tone | Links to |
|---|---|---|---|
| Up | `up` | `up` | `checks_path(status: "up")` |
| Down | `down` plus `verifying` | `down` | `checks_path(status: "down")` |
| Paused | `paused` | `idle` | `checks_path(status: "paused")` |
| Pending | `pending` | `idle` | `checks_path(status: "pending")` |

A tile with count 0 shows the number in muted text. The Down tile with count above 0 has a red left border.
`verifying` counts as Down here because the user should look at it; the link filters `down` only, and that is acceptable.

### Down right now

- Monitors with status `down` or `verifying`, ordered by `status_changed_at` (oldest first, longest outage on top), at most 10.
- Each row: status dot, name (links to the monitor), "for {duration}", cause label from the open incident (or "Verifying").
- More than 10: "and {n} more" linking to `checks_path(status: "down")`.
- None: a green check icon and "All monitors are up."

### Last 24 hours

`Dashboard::Last24HoursComponent`:

| Row | Value |
|---|---|
| Overall uptime | Average of each active monitor's 24h uptime, weighted by monitored seconds. `Monitoring::UptimeFormat`. "No data" if no monitored time |
| Incidents | Incidents of the account overlapping the last 24h |
| Monitors affected | Distinct monitors among those incidents |
| Total downtime | Sum of downtime in the window across monitors (`Incidents::DurationLabel`), "None" when 0 |

Weighted average: `sum(monitored_i - downtime_i) / sum(monitored_i) * 100`, where both come from
`Monitoring::UptimeCalculator` for each monitor. Do not average percentages directly.

### Latest incidents

The 5 newest incidents of the account. Same table as the incidents list (reuse the row partial from spec 006).
"View all" to `incidents_path`.

### Live updates

- Page uses `turbo_refreshes_with method: :morph, scroll: :preserve`.
- Subscribes with `turbo_stream_from Current.account, :dashboard`.
- `Monitoring::BroadcastCheck` (spec 005) also calls `Turbo::StreamsChannel.broadcast_refresh_later_to(check.account, :dashboard)`.
  Turbo debounces refresh broadcasts, so a burst of changes causes one refresh.
- `Incidents::BroadcastIncident` (spec 006) does the same.
- The page also uses `ui--auto-refresh` (spec 008) every 60 seconds, so "for 12m" durations stay current.

### Empty state

Spec 003's empty state gets an action: primary "New monitor" button to `new_check_path`.
The page action "New monitor" in the header shows in both states.

### Copy

`config/locales/en/dashboard.en.yml`: tile labels, card titles, "All monitors are up.", "and %{count} more",
"for %{duration}", "Verifying", row labels of the 24h card, "None", "No data".

## Data

No new tables or indexes. The counts use `index_checks_on_account_id_and_status` (spec 004).

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Dashboard::Overview` | `app/models/dashboard/overview.rb` | Plain Ruby object. Builds every number for the page with a fixed number of queries |
| `Checks::StatusCountsQuery` | `app/queries/checks/status_counts_query.rb` | `account.checks.group(:status).count`, with every status present (0 when missing) |
| `Dashboard::StatusTileComponent` | `app/components/dashboard/status_tile_component.rb` | One tile |
| `Dashboard::DownNowComponent` | `app/components/dashboard/down_now_component.rb` | Down right now card |
| `Dashboard::Last24HoursComponent` | `app/components/dashboard/last_24_hours_component.rb` | 24h card |

### `Dashboard::Overview`

`Dashboard::Overview.new(account, now: Time.current)` exposes:

| Method | Source |
|---|---|
| `status_counts` | `Checks::StatusCountsQuery` (1 query) |
| `down_checks` | 11 checks with status `down` or `verifying`, `includes(:open_incident)` (2 queries). Shows 10, uses the 11th to know there are more |
| `down_total` | From `status_counts` |
| `last_24_hours` | `Monitoring::BulkUptime` over all checks except those paused for the whole window (2 queries for incidents and pauses, 1 for checks) |
| `latest_incidents` | 5 newest with `includes(:check)` (2 queries) |
| `empty?` | `status_counts.values.sum.zero?` |

Total: at most 9 queries, whatever the number of monitors. A request spec asserts the count with 3 and with 30 monitors.

### Performance

- Target (spec 000 §13): under 300 ms server time with 500 monitors.
- `BulkUptime` for 500 monitors loads only incidents and pauses overlapping 24 hours, which is small.
- If the target is missed, cache `last_24_hours` for 30 seconds in `Rails.cache` keyed by account and the minute. Do this only after measuring, and record the numbers in **Implementation notes**.

### Controller

`Dashboard::HomesController#show`: `authorize :home, :show?`, then `@overview = Dashboard::Overview.new(Current.account)`.
Views render components from `@overview` only.

## Edge cases

| Case | Expected behavior |
|---|---|
| No monitors | Empty state with "New monitor" |
| All monitors paused | Tiles show paused count. 24h card "No data". "All monitors are up." is replaced by "No active monitors." |
| 50 monitors down | 10 shown, "and 40 more" |
| Monitor down for 3 days | Shown first, "for 3d 2h" |
| Monitor created 1 hour ago | Counted in 24h with its 1 hour of monitored time |
| Burst of 100 status changes | One refresh thanks to debouncing |

## Security

- Every query is scoped to `Current.account`.
- No new input.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/queries/checks/status_counts_query_spec.rb` | All statuses present, zeros, account scoped |
| `spec/models/dashboard/overview_spec.rb` | Each number, weighted uptime (not plain average), "and more" logic, paused-all-day exclusion, `empty?` |
| `spec/components/dashboard/status_tile_component_spec.rb` | Tones, muted zero, link |
| `spec/components/dashboard/down_now_component_spec.rb` | Rows, empty message, no active monitors message, more link |
| `spec/components/dashboard/last_24_hours_component_spec.rb` | Values and "None" or "No data" |
| `spec/requests/dashboard/homes_spec.rb` | Extend: empty state with button, full state, query count same for 3 and 30 monitors |
| `spec/services/monitoring/broadcast_check_spec.rb` | Extend: also broadcasts dashboard refresh |
| `spec/system/dashboard_spec.rb` | Seed monitors, see tiles. A monitor goes down: page updates without reload and shows it in "Down right now" |

## Done when

- [x] Every task below is complete.
- [x] `/` shows the overview with real data in development and updates live.
- [x] The page uses a fixed number of queries, proven by a test.
- [x] Server time under 300 ms with 500 seeded monitors on a development machine (measure once with a seed script, write the number in **Implementation notes**; the seed script is not committed).
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.
- [x] Phase 1 is complete: the user can sign up, add monitors, receive down and up emails, and see status, incidents and history.

## Tasks

1. `Checks::StatusCountsQuery`, with spec.
2. `Dashboard::Overview`, with spec.
3. Components, with specs.
4. Controller and view, empty state button, live refresh. Broadcast additions. Request specs with query counts.
5. System spec.
6. Measure with 500 monitors. Record the result.

## Open questions

None.

## Implementation notes

- **Measured with 500 monitors** (440 up, 20 down, 5 verifying, 25 paused for 2 days, 10 pending; 100 incidents, 20 open),
  seeded inside a rolled-back transaction on a development machine, logged in through the real login form:
  median **73 ms** over 7 requests (48 to 136 ms), **12 queries**. No cache needed. The seed script was not committed.
- **Development, demo account:** `/` returned 200 in 75 ms with 10 queries and showed real tiles, Down right now,
  the 24 hour card and latest incidents.
- **Weighted uptime:** `Dashboard::Overview#last_24_hours` sums monitored seconds and downtime over all monitors
  (`UptimeCalculator#monitored_seconds` is new). A monitor paused for the whole window adds nothing.
- **Down tile** counts `down` plus `verifying`. Down right now lists the 10 longest outages (oldest `status_changed_at`)
  and an "and N more" link to `/monitors?status=down`. A verifying monitor has no open incident yet, so its cause reads Verifying.
- **Namespace:** `Dashboard::Overview` calls `::Checks::StatusCountsQuery`, because `Dashboard::Checks` exists (spec 009).
- **Live:** `BroadcastCheck` and `BroadcastIncident` also send `broadcast_refresh_later_to(account, :dashboard)`. The page
  morphs on refresh and also reloads every 60 seconds through `ui--auto-refresh`, so durations stay current.
  A system spec runs a check to down and sees the dashboard change without a full reload.
- **Shared incident row:** `dashboard/incidents/_incident_row` is used by the incidents list and the dashboard.
- **Query count:** a request spec shows the same number of queries for 3 and 30 monitors.
