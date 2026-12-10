# 029: SLA policies

| | |
|---|---|
| **Status** | Done |
| **Phase** | 5 |
| **Depends on** | 028 |
| **Domain** | Monitoring |

## Goal

A user makes a "named promise" (research wording): an SLA policy with a target (for example 99.9%), a warning
level (99.95%), a period (monthly, quarterly, yearly) and a set of monitors (all monitors, or chosen groups).
Upscope shows whether the promise is met, at risk or breached, how much downtime budget is left, and emails
owners and admins when the state gets worse.

## Definitions

| Term | Meaning |
|---|---|
| Monitor uptime | `Monitoring::UptimeCalculator` over the current period (paused and maintenance time excluded, spec 000 §8) |
| Policy verdict | Based on the **lowest** monitor uptime in the policy (research: "A monitor with poor uptime lowers the verdict") |
| Met | Lowest uptime >= warning |
| At risk | Target <= lowest uptime < warning |
| Breached | Lowest uptime < target |
| No data | No monitored time yet |
| Downtime budget | `(1 - target / 100) * monitored seconds of the period so far`, per monitor. Used = that monitor's downtime. Remaining = budget minus used (can go negative) |
| Period | Calendar month, quarter or year in the workspace timezone. The current period is in progress |

## Out of scope

- SLA reports for external customers (public SLA pages). Not in v1.
- Business-hours-only SLAs. Not in v1.
- Credits calculation. Not in v1.

## User flow

1. Settings menu "SLA" (spec 027 layout). Empty state "Make a named promise." with "Create SLA policy".
2. Modal in two steps (research pattern):
   - Step 1 "Monitors": "Cover all monitors" (new monitors join automatically; a note says a poor monitor lowers the verdict and cannot be removed) or "Choose groups" (group checkboxes from spec 025).
   - Step 2 "Configuration": name, target %, warning %, period.
3. The SLA page lists policy cards: name, verdict badge, lowest uptime vs target, budget bar for the worst monitor ("12m of 43m used"), number of monitors at risk or breached.
4. A policy page shows a table of monitors (uptime, budget used, remaining, state) and the last 6 completed periods with their verdicts.
5. When a policy goes from Met to At risk, or to Breached, owners and admins get one email per change per period.

## Pages and UI

### Routes

```ruby
namespace :settings do
  resources :sla_policies, path: "sla"
end
```

Standard 7 actions minus none: `index`, `show`, `new`, `create`, `edit`, `update`, `destroy`. The two-step modal is one form with two panels (Stimulus `sla--steps`) posting to `create`.

### Copy

`config/locales/en/sla.en.yml`. Verdict names, budget texts ("{used} of {budget} used", "Over budget by {amount}"), modal texts.

## Data

### Tables

`sla_policies`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | bigint | no | | PK |
| `account_id` | bigint | no | | FK cascade |
| `name` | string | no | | Max 100 |
| `target_percent` | decimal(6,3) | no | | 90.000 to 99.999 |
| `warning_percent` | decimal(6,3) | no | | Greater than target, at most 100 |
| `period` | string | no | `"monthly"` | Enum `monthly`, `quarterly`, `yearly` |
| `covers_all` | boolean | no | `true` | |
| `last_verdict` | string | yes | | For change detection |
| `last_verdict_period_start` | date | yes | | |
| `created_at`, `updated_at` | timestamptz | no | | |

`sla_policy_groups`: `sla_policy_id` (FK cascade), `check_group_id` (FK cascade), unique pair.

### Models

`SlaPolicy`: validations, `checks` (all account checks when `covers_all`, else checks in the chosen groups), `current_period(now)` returns the range in the workspace zone, `previous_periods(n)`.

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Sla::Evaluation` | `app/models/sla/evaluation.rb` | For a policy and a period: per-monitor uptime and budget, lowest uptime, verdict. Fixed queries via `BulkUptime` |
| `Sla::Verdict` | `app/models/sla/verdict.rb` | Pure: thresholds to verdict |
| `Sla::Budget` | `app/models/sla/budget.rb` | Pure: budget math |
| `Sla::CheckPoliciesJob` | `app/jobs/sla/check_policies_job.rb` | Every 15 minutes: evaluate each policy's current period, email on a worse verdict |
| `SlaMailer` | `app/mailers/sla_mailer.rb` | `at_risk`, `breached` |

### Worse-verdict rule

Order: `no_data` < `met` < `at_risk` < `breached` (higher is worse). When the period changes, reset `last_verdict`.
Email only when the new verdict is worse than `last_verdict` in the same period. Then store it. Improvements are stored without email.

Policies: `SlaPolicyPolicy` all actions for `owner`, `admin`; `index` and `show` also for `member`.

## Edge cases

| Case | Expected behavior |
|---|---|
| Target 99.9, warning 99.9 | Invalid: warning must be greater |
| Policy over a group that is deleted | Group link cascades; if no groups remain, the policy shows "No monitors" and verdict No data |
| Monitor created mid-period | Counted from creation |
| First day of a month | Small monitored time: budgets are small. The card notes "Period just started" for the first 24 hours |
| Breached then back above target | Stays "Breached" for the rest of the period only if the lowest uptime is still below target; the verdict always reflects the current numbers. No new email for improvements |
| 200 monitors in a policy | One evaluation with bulk queries |

## Security

- Account scoping, group ids filtered to the account. Member read-only.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/sla/verdict_spec.rb`, `budget_spec.rb` | Thresholds and math, negative remaining |
| `spec/models/sla_policy_spec.rb` | Validations, `checks` for both modes, periods in time zone |
| `spec/models/sla/evaluation_spec.rb` | Lowest uptime rule, per monitor values, fixed query count |
| `spec/jobs/sla/check_policies_job_spec.rb` | Email on worse only, reset on new period |
| `spec/requests/dashboard/settings/sla_policies_spec.rb` | CRUD, policy, group ids scoped |
| `spec/system/sla_policies_spec.rb` | Two-step modal creates a policy, card shows verdict |

## Done when

- [x] Every task below is complete.
- [x] SLA page shows correct verdicts and budgets for seeded data.
- [x] Worse-verdict emails are sent once per change per period.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. Migrations and models. Specs.
2. `Verdict`, `Budget`, `Evaluation`. Specs.
3. Pages, two-step modal, settings menu item, policy. Specs.
4. Job, mailer, recurring entry. Specs.
5. System spec.

## Open questions

None.

## Implementation notes

- Migrations `20261210200626` (`sla_policies`) and `20261210200627` (`sla_policy_groups`).
- `Sla::Evaluation` runs 3 queries whatever the number of monitors (monitors, then incidents and excluded time through
  `Monitoring::BulkUptime`). Monitors without monitored time in the period sort last and do not count for the verdict.
- Worse-verdict emails go only for `at_risk` and `breached` (there is no "met" email). The job stores every verdict
  with `update_columns`, so an improvement followed by a new drop emails again, as the rule says.
- Recipients are confirmed owners and admins. Mails go out with `deliver_later` (`SlaMailer.with(...)`).
- The two-step form is one form with two panels (`sla--steps`). The same partial serves the modal on the list and the
  new and edit pages; after a validation error it opens on step 2.
- Group ids are filtered to the workspace in the controller and validated in the model.
- Dev check: a policy "Dev check SLA" on the demo workspace shows Breached, from the long outage of the "Local test" monitor.
