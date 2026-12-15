# 031: Plans and limits

| | |
|---|---|
| **Status** | Done |
| **Phase** | 6 |
| **Depends on** | 030 |
| **Domain** | Accounts |

## Goal

Every workspace is on a plan. A plan sets limits (monitors, shortest interval, seats, status pages, history)
and turns features on or off. Upscope enforces the plan everywhere a limit applies: UI, API and background
jobs. Users see their usage and a plan comparison on a "Plan" settings page, and a plan badge with "Upgrade"
in the sidebar. Moving to a smaller plan never deletes data at once; it pauses or switches off what no longer fits.

## Out of scope

- Payments, checkout, invoices. Spec 032. Until then, the plan changes only through the admin panel (spec 036) or the console.
- Deleting history older than the plan allows. Spec 033.
- Buying extra seats or extra monitors on top of a plan. Not in v1.
- Free trials. Not in v1.

## Plans

Plans live in code, not in a database table: they change with deploys, need review, and must be the same in
every environment. `config/plans.yml` is the single source. `Plans::Catalog` loads it once.
Spec 000 §6 already points here: no `plans` table.

The numbers are Upscope's own. They follow the shape of the market (research: a free tier with 50 monitors at
5 minutes, paid tiers with 60 second checks, a top tier with 30 seconds), not any one product's price list.

| Limit or feature | `free` | `starter` | `team` | `business` |
|---|---|---|---|---|
| Display name | Free | Starter | Team | Business |
| Monitors (`monitors`) | 50 | 50 | 100 | 500 |
| Shortest interval (`min_interval_seconds`) | 300 | 60 | 60 | 30 |
| Login seats: owner, admin, member (`login_seats`) | 1 | 1 | 3 | 10 |
| Notify-only seats (`notify_seats`) | 0 | 3 | 10 | 50 |
| Status pages (`status_pages`) | 1 | 3 | 10 | 50 |
| History in months (`retention_months`, spec 033) | 3 | 12 | 24 | 24 |
| Custom domain on status pages (`custom_domain`) | no | yes | yes | yes |
| Hide "Powered by Upscope" (`remove_branding`) | no | yes | yes | yes |
| Password on status pages (`status_page_password`) | no | yes | yes | yes |
| Status page subscribers (`subscribers`) | no | yes | yes | yes |
| Webhook channel (`webhooks`) | no | yes | yes | yes |
| Custom HTTP requests: method, headers, body, auth (`custom_http`) | no | yes | yes | yes |
| Maintenance windows (`maintenance_windows`) | no | yes | yes | yes |
| SLA policies (`sla_policies`) | no | no | yes | yes |
| Multi-location checks (`multi_location`, spec 034) | no | no | yes | yes |
| API keys (`api`) | yes | yes | yes | yes |
| Monthly reports | yes | yes | yes | yes |
| Price per month, USD cents (`monthly_price_cents`), display only | 0 | 800 | 2900 | 7900 |
| Price per year, USD cents (`yearly_price_cents`), display only | 0 | 7680 | 27840 | 75840 |

Yearly is 20% below 12 months. Stripe holds the real prices (spec 032). The cents here are for display only, and a
spec 032 test checks they match the Stripe price ids configured.

`config/plans.yml` shape:

```yaml
free:
  name: Free
  position: 0
  limits: { monitors: 50, min_interval_seconds: 300, login_seats: 1, notify_seats: 0, status_pages: 1, retention_months: 3 }
  features: [api, monthly_reports]
  monthly_price_cents: 0
  yearly_price_cents: 0
starter:
  ...
```

`Plans::Catalog`:

- `Plan = Data.define(:key, :name, :position, :limits, :features, :monthly_price_cents, :yearly_price_cents)` with `feature?(name)` and `limit(name)`.
- `Catalog.all` (ordered by `position`), `Catalog.find!(key)`, `Catalog.default` (`free`).
- Loaded once with `YAML.load_file(Rails.root.join("config/plans.yml"), symbolize_names: true)` and frozen. Not `config_for`: that reads one environment section, and plans are the same in every environment.
- Unknown feature or limit names raise `KeyError`. A typo fails loudly in tests.

## Enforcement

One class answers every question: `Plans::Gate.new(account)`.

| Method | Returns |
|---|---|
| `plan` | The `Plan` for `account.plan_key` |
| `feature?(name)` | Boolean |
| `remaining(limit)` | Integer, never below 0 |
| `allowed_intervals` | `Check::INTERVALS` filtered by `min_interval_seconds` |
| `check!(limit_or_feature)` | Raises `Plans::LimitReached` (with `key` and a message) when not allowed |

Usage counts (`Plans::Usage`): monitors = `account.checks.count`; login seats = memberships with role owner, admin or member, **plus open invitations** for those roles; notify seats = notify-only memberships plus open notify-only invitations; status pages = `account.status_pages.count`.

| Where | Rule | Spec changed |
|---|---|---|
| `Monitoring::CreateCheck` | Inside a transaction: `account.lock!` (row lock, so two parallel creates cannot both take the last slot), then `gate.check!(:monitors)`. Return the check with a base error "Your plan allows {n} monitors." | 004 |
| `Check` validation | `interval_seconds >= gate.plan.limit(:min_interval_seconds)`, message "Your plan allows checks every {label} or slower." Interval select shows only allowed values, plus disabled ones labeled "(Upgrade)" | 004 |
| `Check` validation, custom HTTP | Non-default method, headers, body or basic auth need `custom_http` | 016 |
| `Accounts::InviteMembers` | Seats by role; error lists how many seats are left | 026 |
| `Accounts::AcceptInvitation` | Re-checks seats (plan may have changed since the invite). Over limit: "This workspace has no free seats. Ask the owner to upgrade." | 026 |
| Status page create | `status_pages` | 021 |
| Status page settings | `custom_domain`, `remove_branding` (turning `show_branding` off), `status_page_password` (turning it on), `subscribers` | 022, 023 |
| Webhook channel create | `webhooks` | 018 |
| Maintenance window create and enable | `maintenance_windows` | 024 |
| SLA policy create | `sla_policies` | 029 |
| Location select | `multi_location` | 034 |
| API | `Plans::LimitReached` renders 403 `plan_limit` with the message | 030 |

UI rule: a gated control is shown disabled with a small "Upgrade" link to `/settings/plan`, never hidden.
Controllers rescue `Plans::LimitReached` in `Dashboard::BaseController` and show the message as a flash alert (redirect back, 303).

## Downgrade rules

`Plans::ApplyPlanChange.new(account, from:, to:).call` runs whenever `plan_key` changes (admin panel now, Stripe in spec 032).
It never deletes rows. Going up only clears what a previous downgrade paused.

| What no longer fits | Action |
|---|---|
| More monitors than the limit | Pause the newest monitors over the limit with `Monitoring::PauseCheck(reason: "plan_limit")`. Owners get an email listing them |
| Interval below the new minimum | Raise to the minimum (`update_columns` plus `reschedule_for_new_interval`) |
| Custom HTTP settings without the feature | Kept, but the checker ignores them (default GET) and the form shows them disabled with "Upgrade" |
| Custom domain | Custom domain stops serving (`StatusPages::DomainResolver` checks the feature). The page stays at `/status/:slug` |
| Branding | "Powered by Upscope" shows again |
| Password protection | **Kept working.** Removing it would make a private page public. No new passwords can be set |
| Subscribers | Kept. No notifications are sent while the feature is off. Sign-up form hidden |
| Webhook channels | Disabled with reason `plan` (spec 017 disabled state), re-enabled on upgrade |
| Maintenance windows | Kept, skipped by `ApplyWindowsJob` while the feature is off |
| SLA policies | Kept, read-only, no emails |
| Seats over the limit | Nobody is removed. No new invites until under the limit. Team page shows "Over your seat limit" |
| Status pages over the limit | Kept and public. No new pages |
| Multi-location | Monitors fall back to the default location only (spec 034) |
| History beyond `retention_months` | Deleted by spec 033 at the next nightly run. The plan change UI warns first |

On upgrade: resume monitors whose open pause has reason `plan_limit`, oldest first, up to the new limit. Re-enable channels disabled with reason `plan`.

## User flow

1. The sidebar footer shows the plan badge ("Free") and, unless on `business`, an "Upgrade" link to `/settings/plan`.
2. `/settings/plan` (settings menu item "Plan", before "Billing"): usage meters (monitors 12 of 50, seats, status pages), then a comparison table of all plans built from the catalog, current plan marked.
3. In this spec, plan buttons say "Contact us" (mailto from `SUPPORT_EMAIL`). Spec 032 replaces them with checkout.
4. Trying to add a 51st monitor shows the form error with "Upgrade" link.

## Pages and UI

### Routes

```ruby
namespace :settings do
  resource :plan, only: :show
end
```

### Components

| Component | File | Used for |
|---|---|---|
| `Plans::UsageMeterComponent` | `app/components/plans/usage_meter_component.rb` | "12 of 50" with a bar, warn color at 90% |
| `Plans::ComparisonTableComponent` | `app/components/plans/comparison_table_component.rb` | Plans side by side from the catalog |
| `Plans::UpgradeHintComponent` | `app/components/plans/upgrade_hint_component.rb` | Small "Upgrade" link next to a disabled control |
| `Plans::BadgeComponent` | `app/components/plans/badge_component.rb` | Sidebar plan badge |

### Copy

`config/locales/en/plans.en.yml`: limit and feature labels (one per catalog key; a spec checks every key has a label), limit messages, downgrade email.

## Data

### Migrations

1. `AddPlanKeyToAccounts`: `plan_key string, null: false, default: "free"`. Safe (constant default).
2. `AddReasonToCheckPauses`: `reason string, null: false, default: "user"`. Values `user`, `plan_limit`, `suspended` (spec 036). Safe.
3. `AddDisabledReasonToAlertChannels`, only if spec 017 did not already add a reason column. Check the table first; reuse what exists.

### Models

- `Account`: `validates :plan_key, inclusion: { in: -> { Plans::Catalog.keys } }`. `def plan_gate = Plans::Gate.new(self)` (memoized per instance).
- `CheckPause`: `enum :reason, { user: "user", plan_limit: "plan_limit", suspended: "suspended" }, validate: true`.
- `Monitoring::PauseCheck` (spec 009) accepts `reason:` with default `"user"`. `ResumeCheck` unchanged.

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Plans::Catalog` | `app/models/plans/catalog.rb` | Loads `config/plans.yml` |
| `Plans::Gate` | `app/models/plans/gate.rb` | Feature and limit answers |
| `Plans::Usage` | `app/models/plans/usage.rb` | Counts, 4 queries |
| `Plans::LimitReached` | `app/models/plans/limit_reached.rb` | Error with `key` and message |
| `Plans::ChangePlan` | `app/services/plans/change_plan.rb` | Sets `plan_key`, then `ApplyPlanChange`, in one transaction; mails after commit |
| `Plans::ApplyPlanChange` | `app/services/plans/apply_plan_change.rb` | Downgrade and upgrade rules above |
| `PlanMailer` | `app/mailers/plan_mailer.rb` | `monitors_paused` |
| `Dashboard::Settings::PlansController` | `app/controllers/dashboard/settings/plans_controller.rb` | Plan page |

Policies: `PlanPolicy#show?` for owner and admin. Members see the badge only.

## Edge cases

| Case | Expected behavior |
|---|---|
| Two tabs create the 50th and 51st monitor at once | Account row lock: one succeeds, one gets the limit error |
| API creates a monitor over the limit | 403 `plan_limit` |
| Invite 3 people with 1 seat left | Whole request rejected with "1 seat left", no partial invites |
| Pending invites count toward seats | Yes. Revoking an invite frees the seat |
| Downgrade with 80 monitors to a 50 plan | 30 newest paused with reason `plan_limit`. Email lists them |
| User resumes a `plan_limit` paused monitor while over the limit | The limit counts all monitors, paused or not. `ResumeCheck` refuses while the account has more monitors than the limit: "Your plan allows {n} monitors. Delete some or upgrade." |
| `plan_key` in DB is a key removed from YAML | Model invalid, `Gate` raises. A spec asserts every `plan_key` used by seeds exists. Never remove a key without a data migration |
| Heartbeat monitors | Count as monitors. Interval minimum applies too |

## Security

- Every limit is enforced on the server, inside the service that creates the thing. UI hints are only hints.
- The plan comes from `accounts.plan_key`. Users cannot set it: it is not in any permitted params.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/plans/catalog_spec.rb` | YAML loads, every plan has every limit and only known features, positions unique, every key has a locale label, yearly is 20% off |
| `spec/models/plans/gate_spec.rb`, `usage_spec.rb` | Answers per plan, invitations counted |
| `spec/services/monitoring/create_check_spec.rb` | Extend: limit reached, and the account row is locked (assert a `SELECT ... FOR UPDATE` on `accounts` with `ActiveSupport::Notifications` on `sql.active_record`, same approach as spec 020) |
| `spec/models/check_spec.rb` | Extend: interval minimum, custom HTTP gate |
| `spec/services/plans/apply_plan_change_spec.rb` | Every downgrade row, upgrade resumes `plan_limit` pauses only |
| `spec/services/accounts/invite_members_spec.rb` | Extend: seats |
| `spec/requests/dashboard/settings/plans_spec.rb` | Page, policy |
| `spec/requests/api/v1/checks_spec.rb` | Extend: 403 `plan_limit` |
| `spec/system/plan_limits_spec.rb` | Free account hits the monitor limit and sees the upgrade link |

## Done when

- [x] Every task below is complete.
- [x] Every enforcement point in the table rejects over-limit actions in UI and API.
- [x] Changing `plan_key` in the console through `Plans::ChangePlan` applies the downgrade rules.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. `config/plans.yml`, `Catalog`, `Gate`, `Usage`, `LimitReached`. Specs.
2. Migrations, `Account#plan_key`, pause reason. Specs.
3. Enforcement in each service and validation from the table, with UI hints. Specs per changed spec.
4. `ChangePlan`, `ApplyPlanChange`, mailer. Specs.
5. Plan page, components, sidebar badge. Request and component specs.
6. System spec.

## Open questions

None.

## Implementation notes

- Migrations `20261210200629` (`accounts.plan_key`, default `free`) and `20261210200630` (`check_pauses.reason`).
  Existing workspaces start on Free. No plan rules run at migration time; `Plans::ChangePlan` applies them.
- spec 017 already had `alert_channels.disabled_reason`, so webhook channels use it with the value `plan`.
- `Account#plan_gate` is memoized per instance, usage counts included. Services that count right before a write
  (`CreateCheck`, `InviteMembers`, `AcceptInvitation`) build a fresh `Plans::Gate`.
- `CreateCheck` locks the account row, then returns the check with a base error of type `:plan_limit`. The API turns
  that error into 403 `plan_limit`; `Plans::LimitReached` from anywhere else also gives 403 `plan_limit`.
- The interval and custom HTTP rules are `Check` validations that run only when the value changes, so a downgraded
  monitor can still be renamed. The HTTP checker sends a plain GET for a monitor with custom settings on a plan
  without `custom_http`.
- `ResumeCheck` raises `Plans::LimitReached` while the workspace has more monitors than its plan allows.
  `ApplyPlanChange` resumes `plan_limit` pauses itself with `enforce_limit: false`, within the room left.
- Status page rules live in `StatusPage::PlanFeatures`: `custom_domain_live?`, `branding_shown?`,
  `subscriptions_open?` and the "turn on needs the feature" validation. `StatusPage.for_host` keeps its 10 minute
  cache, so a downgraded custom domain stops serving within that time.
- A plan downgrade with seats over the limit shows a note on the Team page; nobody is removed.
- Invitation links show "No free seats" (409) when the plan shrank since the invite, and sign up through such a link
  goes back to that page.
- There is no Accounts resource in the admin panel yet, so a plan changes from the console with
  `Plans::ChangePlan.new(account, to: "team").call`. An admin action can come with spec 032 or later.
- Test accounts default to the `business` plan (factory), so feature specs never hit a limit. Plan specs choose a plan
  with a trait (`create(:account, :free)`).
- "Location select" (spec 034) is not built yet; the `multi_location` feature is in the catalog for it.
- Dev check: the plan page and sidebar badge on Free were checked in the browser, then the demo workspace moved to
  Business with `Plans::ChangePlan` in the console (0 monitors paused).
