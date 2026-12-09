# 036: Admin panel tools for operators

| | |
|---|---|
| **Status** | Ready |
| **Phase** | 6 |
| **Depends on** | 035 |
| **Domain** | Accounts / Operations |

## Goal

Upscope operators (`AdminUser`, ActiveAdmin at `/admin`) can find any workspace or user, see its plan, usage and
health, and fix common support cases without the console: reset a lost 2FA, unlock a user, resend a confirmation,
set a plan for an account without a subscription, suspend an abusive workspace, retry failed alerts and billing
events. Every write action is recorded in an audit log. The admin dashboard shows system health at a glance.

## Out of scope

- Impersonating users ("log in as"). Not in v1: high risk, needs its own design.
- Deleting accounts or users from the admin panel. Users do it themselves (spec 027). Operators use the console with the user's approval.
- Two-factor login for admin users. Not in v1. This spec adds lockable, a login rate limit and an optional IP allow list instead. Recommended as the next security task.
- Editing monitors, channels or status pages of customers. Read-only here.

## Admin security

| Measure | Detail |
|---|---|
| Lockable | Add Devise `:lockable` (and `:trackable`) to `AdminUser`. 5 failed attempts lock for 1 hour (`lock_strategy: :failed_attempts`, `unlock_strategy: :time`) |
| Rate limit | `rate_limit to: 10, within: 5.minutes` on the admin session create, through a small `Admin::SessionsController < ActiveAdmin::Devise::SessionsController` (the agent confirms that class name in the installed activeadmin 4.0.0.beta23 source and how `ActiveAdmin::Devise.config` picks custom controllers) |
| IP allow list | `ADMIN_ALLOWED_IPS` (comma separated IPs or CIDRs). When set, every `/admin` request from another IP gets 404. Empty means no restriction. Implemented as a route constraint `Admin::IpConstraint` around the admin routes, including Mission Control |
| Audit log | Every write action below creates an `admin_audit_events` row |
| No secrets shown | Encrypted columns (`otp_secret`, channel `config`, check secret settings) are never in admin views or filters |

## Pages

All resources live in `app/admin/`. Writes are `member_action` or `batch_action` (both exist in activeadmin 4.0.0.beta23:
`ResourceDSL#member_action`, `DSL#action_item`, `DSL#batch_action`). Default `new`, `create`, `destroy` are removed
with `actions :all, except: %i[new create destroy]` (or `:index, :show` for read-only resources).

### Dashboard (`app/admin/dashboard.rb`, exists)

| Panel | Content | Query |
|---|---|---|
| Accounts | Total, created last 7 days, by plan | `group(:plan_key).count` |
| Monitors | Active, down now, paused | `group(:status).count` |
| Scheduler lag | Active monitors whose `next_check_at` is more than 60 s in the past. Warn color above 0 | One count |
| Locations | Per enabled location: newest result time, "offline" if older than 5 minutes (spec 034 `Locations.health`) | One grouped query |
| Alerts | Failed deliveries in the last 24 hours, link to the filtered list | One count |
| Billing | Billing events with `error_message` and no `processed_at`, link | One count |
| Links | Mission Control Jobs (`/admin/jobs`) | |

### Accounts (`app/admin/accounts.rb`)

- Index: id, name, plan, owner email, monitors count, members count, suspended, created. Filters: name, plan, suspended, created, owner email (custom ransacker or a scope). Counts come from `counter`-free subqueries in a scope with `select`, not N+1 (Bullet must stay quiet).
- Show: details, `Plans::Usage`, billing subscription (status, period end, Stripe ids as text), members table, last 10 incidents, audit events for this account.
- Member actions:

| Action | Rule | Service |
|---|---|---|
| Change plan | Form with plan select and a required note. Refused when the account has a live Stripe subscription (spec 032: Stripe decides the plan) | `Plans::ChangePlan` |
| Suspend | Form with a required reason | `Accounts::Suspend` |
| Unsuspend | Required note | `Accounts::Unsuspend` |

### Users (`app/admin/users.rb`)

- Index: id, name, email, confirmed, locked, 2FA on, last sign in, workspaces count. Filters: email, name, created.
- Show: details, memberships with roles, audit events.
- Member actions, each with a required note:

| Action | Effect |
|---|---|
| Reset 2FA | `Accounts::ResetTwoFactor`: clears `otp_secret`, `otp_backup_codes`, `consumed_timestep`, sets `otp_required_for_login = false`, `two_factor_enabled_at = nil`. Emails the user "Two-factor authentication was turned off by Upscope support" |
| Unlock | Devise `unlock_access!` |
| Resend confirmation | Devise `send_confirmation_instructions`. Only for unconfirmed users |

Before "Reset 2FA" the panel shows the support checklist: confirm identity through the account email, never through the requester's word alone.

### Read-only resources

| Resource | File | Notes |
|---|---|---|
| Checks | `app/admin/checks.rb` | Filters: account id, kind, status. Columns: name, kind, target, interval, status, last checked. `settings` shown with secret keys filtered |
| Incidents | `app/admin/incidents.rb` | Filters: account, state, started |
| Alert deliveries | `app/admin/alert_deliveries.rb` | Filters: status, channel kind, created. Batch action "Retry" for `failed` rows: resets to `pending` and enqueues `Alerting::DeliverAlertJob` (spec 007) |
| Billing events | `app/admin/billing_events.rb` | Filters: type, processed, has error. Member action "Reprocess": enqueues `Billing::ProcessEventJob` (idempotent by design, spec 032) |
| Admin audit events | `app/admin/admin_audit_events.rb` | Index and show only |

Every write in the table above, including batch retry and reprocess, records an audit event.

## Suspension

`accounts` new columns: `suspended_at timestamptz`, `suspension_reason string` (max 500).

`Accounts::Suspend.new(account, admin:, reason:).call`:

1. In a transaction: set `suspended_at`, `suspension_reason`.
2. Pause every non-paused monitor with `Monitoring::PauseCheck(reason: "suspended")` (spec 031 pause reasons).
3. Audit event.

Effects while suspended:

| Area | Behavior |
|---|---|
| Dashboard | `Dashboard::BaseController` renders a "This workspace is suspended. Contact {SUPPORT_EMAIL}." page (status 403) for every action, except account switching (spec 026) and logout |
| API | 403 `account_suspended` |
| Public status pages and custom domains | 404 |
| Heartbeat pings | 404 (no state change) |
| Alerts and reports | None (monitors are paused; monthly report job skips suspended accounts) |
| Billing | Unchanged. The operator handles refunds in Stripe |

`Accounts::Unsuspend`: clear the columns, resume monitors whose open pause has reason `suspended` (respecting the plan limit, spec 031), audit event.

## Data

`admin_audit_events`

| Column | Type | Null | Notes |
|---|---|---|---|
| `id` | bigint | no | PK |
| `admin_user_id` | bigint | yes | FK `on_delete: :nullify` |
| `action` | string | no | For example `plan_changed`, `account_suspended`, `two_factor_reset` |
| `subject_type` | string | no | `Account`, `User`, `AlertDelivery`, `BillingEvent` |
| `subject_id` | bigint | no | No FK (polymorphic). Index on (`subject_type`, `subject_id`) |
| `account_id` | bigint | yes | For filtering. No FK, so the trail outlives a deleted account |
| `note` | text | yes | Required by the UI for user facing actions |
| `details` | jsonb | no | Default `{}`. For example `{ from: "free", to: "team" }`. Never secrets |
| `created_at` | timestamptz | no | Index |

Kept forever in v1 (not part of spec 033).

### Migrations

1. `AddLockableTrackableToAdminUsers`: `failed_attempts integer not null default 0`, `unlock_token string`, `locked_at timestamptz`, trackable columns. Safe additions. Unique index on `unlock_token` (concurrent, own migration).
2. `AddSuspensionToAccounts`.
3. `CreateAdminAuditEvents`.

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Admin::Audit` | `app/services/admin/audit.rb` | `record!(admin:, action:, subject:, note:, details: {})` |
| `Admin::IpConstraint` | `app/constraints/admin/ip_constraint.rb` | `matches?(request)` against `ADMIN_ALLOWED_IPS` with `IPAddr#include?` |
| `Admin::SessionsController` | `app/controllers/admin/sessions_controller.rb` | Login rate limit |
| `Accounts::Suspend`, `Accounts::Unsuspend` | `app/services/accounts/` | Above |
| `Accounts::ResetTwoFactor` | `app/services/accounts/reset_two_factor.rb` | Above, plus mail |
| `Admin::HealthSnapshot` | `app/models/admin/health_snapshot.rb` | Dashboard numbers, at most 8 queries |

Admin actions call the same services as the app. No business logic in `app/admin/` files beyond calling a service and the audit.

## Edge cases

| Case | Expected behavior |
|---|---|
| Change plan on an account with an active Stripe subscription | Refused with "This account pays through Stripe. Change the plan in Stripe." |
| Suspend an already suspended account | No change, flash notice |
| Unsuspend when the plan now allows fewer monitors | Resumes up to the limit, the rest stay paused with reason `plan_limit` |
| User paused a monitor before suspension | Its pause reason stays `user`, so unsuspend leaves it paused |
| Reset 2FA for a user without 2FA | Button hidden. Action refuses |
| Admin user deleted | Audit rows keep `admin_user_id = null` and remain |
| `ADMIN_ALLOWED_IPS` has a bad entry | Boot fails with a clear error (validated in an initializer) |
| Request through a proxy | Uses `request.remote_ip` (relies on `config.action_dispatch.trusted_proxies` being right in production; noted in the deploy doc) |

## Security

- Admin login: lockable, rate limited, optional IP allow list. Mission Control sits behind the same constraint.
- No secret column in any admin view, filter or CSV export. CSV download is disabled (`config.download_links = false` per resource) to avoid bulk PII exports.
- Every write is audited with the admin, the subject and a note.
- Brakeman clean. ActiveAdmin filters only on listed columns (ransack allow lists: `ransackable_attributes` and `ransackable_associations` on each model, returning only the filter columns).

## Tests

| Spec file | What it proves |
|---|---|
| `spec/services/accounts/suspend_spec.rb`, `unsuspend_spec.rb` | Pauses with reason, resume rules, audit |
| `spec/services/accounts/reset_two_factor_spec.rb` | Columns cleared, mail sent, audit |
| `spec/constraints/admin/ip_constraint_spec.rb` | Empty list, IP, CIDR, IPv6 |
| `spec/models/admin/health_snapshot_spec.rb` | Numbers, query count |
| `spec/requests/admin/accounts_spec.rb`, `users_spec.rb` | Each member action as an admin, refused cases, not logged in redirects, no secrets in HTML |
| `spec/requests/admin/sessions_spec.rb` | Lock after 5 failures, rate limit |
| `spec/requests/dashboard/suspended_account_spec.rb` | Dashboard 403 page, API 403, status page 404, heartbeat 404 |
| `spec/requests/admin/alert_deliveries_spec.rb`, `billing_events_spec.rb` | Retry and reprocess enqueue jobs and audit |
| `spec/system/admin_support_spec.rb` | Admin finds a user by email and resets 2FA with a note |

## Done when

- [ ] Every task below is complete.
- [ ] Every admin action in this spec works and leaves an audit event.
- [ ] Spec 027's "support resets via ActiveAdmin" case is covered.
- [ ] All tests listed above exist and pass.
- [ ] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. Admin security: lockable, trackable, session rate limit, IP constraint. Specs.
2. `admin_audit_events`, `Admin::Audit`. Specs.
3. Accounts and users resources with actions. Suspension services and app wide effects. Specs.
4. Read-only resources, retry and reprocess. Specs.
5. Dashboard with `HealthSnapshot`. System spec.

## Open questions

None.

## Implementation notes

None yet.
