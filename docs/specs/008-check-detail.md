# 008: Check detail page

| | |
|---|---|
| **Status** | Done |
| **Phase** | 1 |
| **Depends on** | 007 |
| **Domain** | Monitoring |

## Goal

Each monitor gets its own page: current status and for how long, uptime for several periods,
a 30-day uptime bar, a response time chart with ranges, and its latest incidents.
This spec also builds `Monitoring::UptimeCalculator`, the only place where uptime is computed (spec 000 §8).

## Out of scope

- Pause and resume button. Spec 009 adds it to this page's header.
- Paused and maintenance time in uptime. Spec 009 adds paused time, spec 024 maintenance. The calculator has a hook for exclusions now.
- SSL and domain expiry cards. Spec 015.
- Per-location numbers. Spec 034.
- Export, custom date ranges. Not in v1.

## User flow

1. On `/monitors` the user clicks a monitor name. Opens `/monitors/:id`.
2. Sees the status header: green dot, "Up", "for 3h 12m", checked every 1 minute, last check "20s ago".
3. Sees uptime boxes: last 24 hours, 7 days, 30 days, 365 days.
4. Sees a 30-day bar. Hovering a day shows "Mar 4: 99.931%, down 1m".
5. Sees the response time chart for the last 24 hours, switches to 7 days or 30 days.
6. Sees the latest 5 incidents and a link to all of them.
7. The page refreshes itself every 60 seconds.

## Pages and UI

### Routes

Change `resources :checks, path: "monitors", except: :show` to `resources :checks, path: "monitors"`.

| Method | Path | Controller#action | Page or result |
|---|---|---|---|
| GET | `/monitors/:id` | `Dashboard::ChecksController#show` | Detail page. Param `range`: `24h` (default), `7d`, `30d` |

Also:

- Monitors list: name links to `check_path(check)` instead of the edit page.
- After create and update, redirect to `check_path(check)` instead of the list.
- Incident detail (spec 006): "Open monitor" links to `check_path`.
- Incidents list: support `check_id` param to filter by one monitor (scoped to the account; unknown id gives an empty list).

### Layout of the page

```
[dot] Up  for 3h 12m                                    [Edit]
example.com  https://example.com   HTTP  Every 1 min  Last check 20s ago

+-----------+-----------+-----------+-----------+
| 24 hours  | 7 days    | 30 days   | 365 days  |
| 100%      | 99.982%   | 99.990%   | No data   |
| 0 incid.  | 1 incid.  | 2 incid.  |           |
+-----------+-----------+-----------+-----------+

Last 30 days  |||||||||||||||||||||||||||||| (one bar per day)

Response time        [24 hours] [7 days] [30 days]
 avg 182 ms   min 95 ms   max 1.2 s
 (SVG line chart)

Latest incidents                                    View all
 table: status, cause, started, duration
```

### Header

- `Ui::StatusDotComponent` with status label, then "for {duration}" from `status_changed_at` (`Incidents::DurationLabel`). Hidden when `status_changed_at` is nil.
- Name as `<h1>`. Target as an external link (`target="_blank"`, `rel="noopener noreferrer nofollow"`).
- Badge "HTTP", interval label, "Last check {time ago}" or "Never checked".
- Page action: secondary button "Edit" to `edit_check_path`.

### Uptime boxes

`Checks::UptimeSummaryComponent` with four periods: 24 hours, 7 days, 30 days, 365 days.
Each shows the percent (format below) and the number of incidents overlapping the period.
Color: `text-up` at 99.9% or more, `text-warn` from 99% to below 99.9%, `text-down` below 99%, `text-fg-muted` for "No data".

Percent format (`Monitoring::UptimeFormat.call(value)`):

| Value | Shown |
|---|---|
| `nil` | No data |
| exactly 100 | 100% |
| otherwise | 3 decimals, floored, not rounded: 99.9996 shows `99.999%`, never `100.000%` |

### 30-day bar

`Checks::UptimeBarComponent`, arguments `days:` (array of `{ date:, uptime: }`, oldest first).

- 30 equal bars in one row, height 32px, 2px gap, rounded.
- Bar color: same thresholds as the boxes. `nil` (no data that day) is `bg-idle` at 40% opacity.
- Each bar has a `title` attribute: "{Mon d}: {percent}, down {duration}" or "{Mon d}: No data".
- Days are the user's local days (from `Time.zone`), today last. Today counts until now.

### Response time chart

- Range tabs (`Ui::TabsComponent`): "24 hours", "7 days", "30 days". Links set `range`. The chart card sits in a
  `<turbo-frame id="response_time">` and the tabs target it, so switching does not reload the whole page.
- Summary line: avg, min, max over the range from the data below. "No data" when empty.
- Chart: `Charts::LineChartComponent` (below).
- Note under the 7 and 30 day chart, muted: "Grouped by hour (UTC)" or "Grouped by day (UTC)".

| Range | Source | Points |
|---|---|---|
| `24h` | `check_results`, grouped in SQL with `date_bin('15 minutes', checked_at, TIMESTAMPTZ '2000-01-01')`, `avg(response_time_ms)` of passed results | Up to 96 |
| `7d` | `check_stats_hourly`, `response_time_sum_ms / responses_count` | Up to 168 |
| `30d` | `check_stats_daily`, same formula | Up to 30 |

Missing buckets are gaps in the line, not zeros.

### `Charts::LineChartComponent`

`app/components/charts/line_chart_component.rb`. Server-rendered SVG, no JavaScript.

| Argument | Meaning |
|---|---|
| `points:` | Array of `[Time, Numeric or nil]`, sorted by time |
| `range:` | `Range` of `Time`, the x axis span |
| `unit:` | `:ms`. Used for axis labels (`250 ms`, `1.2 s`) |
| `height:` | Default 200 |

Rules:

- `viewBox="0 0 800 {height}"`, `preserveAspectRatio="none"` on the plot, width 100%.
- Y axis from 0 to a "nice" max (next of 1, 2, 2.5, 5 times a power of 10 above the max value). 4 grid lines with labels.
- X axis: 5 labels spread over the range. Format `%H:%M` for 24h, `%b %-d` otherwise, in `Time.zone`.
- A `nil` point breaks the line into separate `<polyline>` segments. A single isolated point renders as a small circle.
- Line color `stroke-primary`, area under it `fill-primary/10`.
- `role="img"` and an `aria-label` like "Response time, average 182 ms".
- All number formatting and scaling lives in a plain Ruby class `Charts::Scale` (`app/models/charts/scale.rb`), unit tested separately.

### Latest incidents

Table of the 5 newest incidents of this check (status badge, cause, started, duration), each linking to the incident.
"View all" links to `incidents_path(check_id: check.id)`. Empty: "No incidents. Nice."

### Auto refresh

- Stimulus controller `ui--auto-refresh` in `app/javascript/controllers/ui/auto_refresh_controller.js`.
  Value `interval` (seconds, default 60). Every interval, if the tab is visible (`document.visibilityState`), calls
  `Turbo.visit(window.location.href, { action: "replace" })`.
- The page uses `turbo_refreshes_with method: :morph, scroll: :preserve`, so the refresh keeps the scroll position.
- Stops when the element disconnects.

### Copy

`config/locales/en/checks.en.yml`: period names, "for %{duration}", "Last check %{time} ago", "Never checked",
"No data", chart notes, empty incidents text, `range` tab labels.

## Data

No new tables. One new index, only if `EXPLAIN` shows the 24h chart query is not using an index:
none is expected, because `index_check_results_on_check_id_and_checked_at` covers it.

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Monitoring::UptimeCalculator` | `app/services/monitoring/uptime_calculator.rb` | Uptime percent for one check over one or many ranges |
| `Monitoring::UptimeFormat` | `app/models/monitoring/uptime_format.rb` | Percent to text |
| `Checks::DailyUptimeQuery` | `app/queries/checks/daily_uptime_query.rb` | The 30 day values for the bar |
| `Checks::ResponseTimeSeriesQuery` | `app/queries/checks/response_time_series_query.rb` | Points for a range, per the source table |
| `Charts::Scale` | `app/models/charts/scale.rb` | Nice max, ticks, point to pixel mapping, unit labels |
| `Checks::UptimeSummaryComponent` | `app/components/checks/uptime_summary_component.rb` | The four boxes |
| `Checks::UptimeBarComponent` | `app/components/checks/uptime_bar_component.rb` | The 30 day bar |
| `Charts::LineChartComponent` | `app/components/charts/line_chart_component.rb` | SVG chart |

### `Monitoring::UptimeCalculator`

```ruby
calc = Monitoring::UptimeCalculator.new(check, now: Time.current)
calc.percent(range)          # Float 0..100, or nil
calc.downtime_seconds(range) # Integer
calc.percents(ranges)        # Array, one query for all ranges
```

Steps for a range `[a, b)`:

1. Clip: `a = max(a, check.created_at)`, `b = min(b, now)`. If `b <= a`: return `nil`.
2. Load incidents with `check.incidents.overlapping(widest range)` **once** per calculator and keep them in memory.
3. `downtime` = sum over incidents of the overlap of `[started_at, resolved_at || now)` with `[a, b)`.
4. `excluded` = `exclusions(a, b)`. Returns 0 in this spec. Specs 009 and 024 add paused and maintenance intervals here.
   Exclusion intervals and incident intervals can overlap; merge them so no second is counted twice (downtime inside an excluded interval does not count as downtime).
5. `monitored = (b - a) - excluded`. If `monitored <= 0`: `nil`.
6. Return `(monitored - downtime_not_excluded) / monitored * 100`.

All interval math lives in a small module `Monitoring::Intervals` (`app/models/monitoring/intervals.rb`)
with `overlap(a, b)`, `merge(list)` and `total(list)`, fully unit tested.

### `Checks::DailyUptimeQuery`

`call(check, days: 30)` builds 30 local-day ranges from `Time.zone`, and returns
`[{ date:, uptime:, downtime_seconds: }]` using one `UptimeCalculator` (one incident query).

### `Checks::ResponseTimeSeriesQuery`

`call(check, range_key)` returns `[[Time, Float or nil], ...]` with every bucket in the range present (gaps as `nil`).
Bucket times are filled in Ruby after one SQL query.

### Controller

`show`:

1. `@check = Current.account.checks.find(params[:id])`, `authorize @check`.
2. `@range_key = %w[24h 7d 30d].include?(params[:range]) ? params[:range] : "24h"`.
3. Build the calculator once and pass values to components. No queries in views or components.
4. When the request is a Turbo Frame request for `response_time`, render only the chart partial.

`CheckPolicy#show?`: `owner`, `admin`, `member`.

## Edge cases

| Case | Expected behavior |
|---|---|
| Monitor created 2 hours ago | 24h uses 2 hours. 7d, 30d, 365d use the same 2 hours, not "No data" |
| Monitor created 10 seconds ago, never checked | All boxes show 100% if no incident, because time was monitored. Bars before creation day show "No data" |
| Ongoing incident | Counts as downtime until now. Duration grows on refresh |
| Incident started before the range | Only the overlap counts |
| 99.99996% | Shows `99.999%` |
| No passed results in 24h (monitor down all day) | Chart shows "No data". Uptime box shows the real low percent |
| Daylight saving change in the user's timezone | Local day ranges come from `Time.zone`, so a day may be 23 or 25 hours. Math still correct |
| `range=junk` | Falls back to `24h` |
| Another account's monitor | 404 |

## Security

- Account scoping and `CheckPolicy#show?`.
- The target link uses `rel="noopener noreferrer nofollow"`.
- SVG is built from numbers only. Labels pass through ERB escaping.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/monitoring/intervals_spec.rb` | Overlap, merge, total, edge touching intervals |
| `spec/services/monitoring/uptime_calculator_spec.rb` | Clipping, nil cases, ongoing incident, incident across boundary, multiple ranges with one query (count queries) |
| `spec/models/monitoring/uptime_format_spec.rb` | Every row of the format table |
| `spec/models/charts/scale_spec.rb` | Nice max, ticks, unit labels, mapping |
| `spec/queries/checks/daily_uptime_query_spec.rb` | 30 local days, DST day, today partial |
| `spec/queries/checks/response_time_series_query_spec.rb` | Each range, gaps, only passed results in 24h |
| `spec/components/charts/line_chart_component_spec.rb` | Segments split on nil, single point circle, labels, aria-label |
| `spec/components/checks/uptime_summary_component_spec.rb` | Colors per threshold, No data |
| `spec/components/checks/uptime_bar_component_spec.rb` | 30 bars, titles, colors |
| `spec/requests/dashboard/checks_spec.rb` | Extend: show, each range, frame request renders only the chart, other account 404, redirects after create and update |
| `spec/requests/dashboard/incidents_spec.rb` | Extend: `check_id` filter, foreign id gives empty list |
| `spec/system/check_detail_spec.rb` | Open from list, see boxes, bar and chart, switch range without full reload |

Use `travel_to` in every time-based test.

## Done when

- [x] Every task below is complete.
- [x] The detail page shows real numbers in development for seeded monitors.
- [x] Uptime is computed only in `Monitoring::UptimeCalculator`.
- [x] Switching chart range updates only the chart frame.
- [x] The page refreshes every 60 seconds while visible.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. `Monitoring::Intervals`, `UptimeCalculator`, `UptimeFormat`, with specs.
2. `Charts::Scale`, `Charts::LineChartComponent`, with specs.
3. `DailyUptimeQuery`, `ResponseTimeSeriesQuery`, with specs.
4. `UptimeSummaryComponent`, `UptimeBarComponent`, with specs.
5. Route, `show` action, policy, view, frame. Redirect and link changes. Incidents `check_id` filter. Request specs.
6. `ui--auto-refresh` controller.
7. System spec.

## Open questions

None.

## Implementation notes

- **`UptimeCalculator`** loads incidents once for the widest range asked so far, and again only for a wider range.
  It also has `incidents_count(range)` (from the loaded incidents), so the uptime boxes run no extra query.
  The controller passes the same calculator to `Checks::DailyUptimeQuery` (`calculator:`), so the page makes one incident query.
- **Exclusions:** `exclusions(start, finish)` returns a list of intervals (empty for now). Downtime is
  `total(incidents + excluded) - total(excluded)`, so time inside an exclusion never counts as downtime.
- **`UptimeFormat`** floors with `BigDecimal(value.to_s)`, because float math turns 99.9 into 99.899. It also gives the
  text and bar colors (`text_color`, `bar_color`), shared by the boxes and the bar.
- **`Charts::Scale.nice_max`** returns a value at or above the max (200 stays 200). Ticks are the 4 lines above 0.
- **`Charts::LineChartComponent`:** the SVG plot stretches (`preserveAspectRatio="none"`, `vector-effect="non-scaling-stroke"`);
  axis labels are HTML around it, so text never stretches. Renders nothing without values; the view shows "No data".
- **`ResponseTimeSeriesQuery`** is an object: `new(check, range_key)`, then `call` (points), `range` (x axis) and
  `note_key`. Buckets are UTC.
- **Day bar title:** a day with no downtime shows "Dec 9: 100%" without ", down 0s".
- **Header:** name is the page `<h1>`; status dot, label and "for {duration}" sit in the page badge slot (from spec 006).
- **Frame:** `turbo-frame#response_time` has `data-turbo-action="advance"`, so the URL keeps `range`, and the auto refresh
  keeps the chosen range.
- **Auto refresh:** `ui--auto-refresh` restarts its timer when `interval` changes (`intervalValueChanged`). The system spec
  sets it to 1 second and checks the page updates without a full reload and keeps the scroll.
- **Incidents filter:** the tabs keep `check_id`.
- **Index:** `EXPLAIN` of the 24h query (with seq scans off, since the dev table is tiny) uses
  `index_check_results_on_check_id_and_checked_at` on the current partition only. No new index.
- **Copy:** `checks.en.yml` had a second top-level `checks:` key by mistake during this spec, which hid the first one;
  merged into one block. `charts.en.yml` holds the chart aria label.
- **Manual run:** the 4 dev monitors show real numbers. A monitor that went down before spec 006 shows 100%, since
  uptime comes from incidents only.
