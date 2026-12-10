# 028: Monthly email reports

| | |
|---|---|
| **Status** | Done |
| **Phase** | 5 |
| **Depends on** | 027 |
| **Domain** | Monitoring |

## Goal

On the first day of each month, every member who wants it gets an email summary of the last month for each
workspace they belong to: overall uptime, worst monitors, incidents and downtime, compared with the month before.
The same report is viewable in the browser.

## Out of scope

- Weekly reports, custom date ranges, PDF export. Not in v1.
- Per-status-page reports for customers. Not in v1.

## User flow

1. On the 1st, around 09:00 in the workspace's timezone, the email "Your Upscope report for November 2026" arrives.
2. It shows: overall uptime (and the change from October, for example "+0.02 points"), number of incidents, total downtime, longest incident,
   then a table of up to 20 monitors sorted by lowest uptime, and "View full report" linking to the web page.
3. `/reports/2026-11` shows the same, with all monitors.
4. Settings, Notifications: toggle "Monthly email report" (on by default). The email has a one-click "Turn off monthly reports" link.

## Pages and UI

### Routes

```ruby
resources :reports, only: %i[index show], param: :month, constraints: { month: /\d{4}-\d{2}/ }
namespace :settings do
  resource :notifications, only: %i[show update]
end
```

Public: `post "/reports/unsubscribe/:token", to: "report_unsubscribes#create"` and `get` showing a confirm button (same pattern as spec 023).

| Method | Path | Controller#action | Result |
|---|---|---|---|
| GET | `/reports` | `Dashboard::ReportsController#index` | List of months available (since the workspace was created, up to the last full month) |
| GET | `/reports/:month` | `#show` | Report for that month (must be a full past month) |
| GET, PATCH | `/settings/notifications` | `Dashboard::Settings::NotificationsController` | Toggle |

The reports index is linked from the dashboard home (spec 010) as a small "Monthly reports" link under "Last 24 hours". No sidebar item.

### Report content (`Reports::MonthlyReport`)

| Item | Definition |
|---|---|
| Period | The calendar month in the workspace timezone |
| Overall uptime | Weighted by monitored time across monitors that existed during the month (spec 010 formula) |
| Change | Overall uptime minus the previous month's, in percentage points, 3 decimals. Hidden when the previous month has no data |
| Incidents | Incidents overlapping the month |
| Total downtime | Sum over monitors of downtime inside the month |
| Longest incident | Monitor name, start, duration (clipped to the month) |
| Monitors table | Name, uptime, incidents, downtime. Sorted by uptime ascending, then name. Email: first 20 and "and {n} more". Web: all |

## Data

### Migrations

1. `AddMonthlyReportsToUsers`: `monthly_report_enabled boolean not null default true`, `report_unsubscribe_token` string (unique, filled for existing users in a separate data step: rake task `reports:backfill_tokens`, run by the user).
2. `CreateReportDeliveries`: `account_id` (FK cascade), `month` (date, first of month), `sent_at`, `recipients_count`, timestamps. Unique (`account_id`, `month`).

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Reports::MonthlyReport` | `app/models/reports/monthly_report.rb` | Builds every number for one account and month with a fixed number of queries (uses `Monitoring::BulkUptime`, spec 009) |
| `Reports::SendMonthlyReportsJob` | `app/jobs/reports/send_monthly_reports_job.rb` | Hourly. Finds accounts whose local date is the 1st, local hour is 9 or later, and with no `report_deliveries` row for last month |
| `Reports::DeliverForAccount` | `app/services/reports/deliver_for_account.rb` | Creates the delivery row first (unique index guards double sends), builds the report once, mails each recipient |
| `ReportMailer` | `app/mailers/report_mailer.rb` | `monthly(user, report)` |

Recipients: confirmed members with `monthly_report_enabled`, roles `owner`, `admin`, `member` (not notify-only), of accounts with at least one monitor.

Schedule: `recurring.yml` `send_monthly_reports` every hour at minute 5, `maintenance` queue.

## Edge cases

| Case | Expected behavior |
|---|---|
| Workspace created on Nov 20 | November report covers Nov 20 to 30 |
| Monitor deleted during the month | Not in the report (its incidents are gone with it) |
| No monitors | No email |
| Job runs twice in the hour | One send per account and month |
| Server down at 09:00 on the 1st | A later hourly run the same day still sends it, because the rule is "local date is the 1st and hour 9 or later" and no delivery row exists yet |
| `/reports/2026-13` or a future month | 404 |
| Another account's report | Not possible: reports are for `Current.account` only |

## Security

- Unsubscribe token per user, one-click POST, GET shows a button only.
- Reports scoped to the current account.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/reports/monthly_report_spec.rb` | Every number, partial first month, change vs previous, sorting, fixed query count |
| `spec/jobs/reports/send_monthly_reports_job_spec.rb` | Time zone matching, after-9 rule, once per month |
| `spec/services/reports/deliver_for_account_spec.rb` | Recipients rule, delivery row first |
| `spec/mailers/report_mailer_spec.rb` | Subject, top 20, unsubscribe link and headers |
| `spec/requests/dashboard/reports_spec.rb` | Index months, show, invalid months 404 |
| `spec/requests/dashboard/settings/notifications_spec.rb` | Toggle |
| `spec/requests/report_unsubscribes_spec.rb` | GET no change, POST turns off |

## Done when

- [x] Every task below is complete.
- [x] Running the job with `travel_to` the 1st at 09:05 in development sends the report to `/letter_opener`.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. Migrations, backfill rake task. Specs.
2. `Reports::MonthlyReport`. Specs.
3. Job, delivery service, mailer, recurring entry. Specs.
4. Web report pages, notifications settings, unsubscribe. Specs.

## Open questions

None.

## Implementation notes

- Migrations `20261210200623` (user columns), `20261210200624` (unique index on the token, added concurrently,
  as strong_migrations asks) and `20261210200625` (`report_deliveries`).
- New users get the token from `has_secure_token :report_unsubscribe_token`. `reports:backfill_tokens` fills old users;
  `DeliverForAccount` also gives a missing token just before mailing, so no email goes out with a broken link.
- The mailer runs with `deliver_now` inside the job: the report object is built once and is not serializable.
  If a send fails after the delivery row exists, that month is not retried (the row is the double-send guard).
- `Reports::MonthlyReport` runs 6 queries whatever the number of monitors: monitors, incidents and excluded time for the
  month and the month before, and the longest incident. Monitors paused all month (no monitored time) sort last.
- The recurring entry uses the cron string `5 * * * *`.
- The report link in the email opens the report of the reader's current workspace (reports are for `Current.account` only).
- Dev check: `SendMonthlyReportsJob.perform_now(now: 2027-01-01 09:05 local)` sent the December report to letter_opener.
