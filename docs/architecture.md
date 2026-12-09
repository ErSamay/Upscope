# Architecture

How the Upscope Rails app (`upscope-app/`) is organized, and where new code goes.

The approach mixes patterns from large Rails codebases:

- Small models and RESTful controllers (Basecamp / 37signals)
- Reusable UI components (GitHub ViewComponent)
- `services`, `queries` and `policies` folders (GitLab)
- Grouping by domain (Shopify)

## Domains

| Domain | Owns | Namespace |
|---|---|---|
| Accounts | Users, teams, memberships, roles | `Accounts` |
| Monitoring | Checks and check results | `Monitoring` |
| Incidents | Downtime records, timeline, root cause | `Incidents` |
| Alerting | Alert contacts and delivery channels | `Alerting` |
| Status Pages | Public pages, subscribers, announcements | `StatusPages` |
| Maintenance | Maintenance windows | `Maintenance` |

### Naming: `Check`, not `Monitor`

Ruby already defines a `Monitor` class. A model with that name clashes with it.
Use `Check` for a configured monitor and `CheckResult` for each run.
See `docs/decisions/0001-name-checks-not-monitors.md`.

## Where code goes

| Code | Folder | Example |
|---|---|---|
| Model (data, associations, validations) | `app/models/` | `check.rb` |
| Concern used by one model only | `app/models/<model>/` | `app/models/check/schedulable.rb` |
| Concern shared by many models | `app/models/concerns/` | `tokenable.rb` |
| Logged-in pages | `app/controllers/dashboard/` | `Dashboard::ChecksController` |
| Public pages (no login) | `app/controllers/public/` | `Public::StatusPagesController` |
| JSON API | `app/controllers/api/v1/` | `Api::V1::ChecksController` |
| Business logic (one task per class) | `app/services/<domain>/` | `Monitoring::RunCheck` |
| One checker per check type | `app/services/monitoring/checkers/` | `HttpChecker`, `DnsChecker` |
| One sender per alert channel | `app/services/alerting/channels/` | `SlackChannel` |
| Background jobs | `app/jobs/<domain>/` | `Monitoring::RunCheckJob` |
| Complex database reads | `app/queries/<model>/` | `Checks::DueForRunQuery` |
| Permissions | `app/policies/` | `CheckPolicy` |
| Custom validators | `app/validators/` | `UrlValidator` |
| Reusable UI pieces | `app/components/ui/` | `Ui::ButtonComponent` |
| Domain UI pieces | `app/components/<domain>/` | `Checks::UptimeBarComponent` |
| Page templates | `app/views/<area>/<resource>/` | `dashboard/checks/index.html.erb` |
| JSON responses | `app/views/api/v1/<resource>/` | `index.json.jbuilder` |
| Stimulus controllers | `app/javascript/controllers/<area>/` | `ui/dropdown_controller.js` |
| Component CSS | `app/assets/stylesheets/components/` | `buttons.css` |
| ActiveAdmin pages | `app/admin/` | `checks.rb` |
| Routes | `config/routes/<area>.rb` | `dashboard.rb`, `api.rb` |
| Translations | `config/locales/en/` | `checks.en.yml` |
| Development seed data | `db/seeds/development/` | `checks.rb` |
| Tests | `spec/`, mirroring `app/` | `spec/services/monitoring/run_check_spec.rb` |

## Size and shape rules

| Rule | Detail |
|---|---|
| One class per file | File name matches the class name |
| Class at most 150 lines | Enforced by RuboCop (`Metrics/ClassLength`) |
| Method at most 15 lines | Enforced by RuboCop (`Metrics/MethodLength`) |
| Only the 7 REST actions in a controller | A custom action becomes its own controller. Pausing a check is `Dashboard::Checks::PausesController#create` |
| Thin models | Move extra behavior into concerns under `app/models/<model>/` |
| Services do one thing | Name with a verb (`RunCheck`, `OpenIncident`). One public method: `call` |
| One Stimulus controller per behavior | Under 100 lines. Name it after the behavior (`dropdown`, `clipboard`) |
| Build UI from components | Write a button, badge or card once, reuse it everywhere |
| Routes split by area | `config/routes.rb` only draws the files in `config/routes/` |
| Tests mirror the app | `app/x/y.rb` is tested in `spec/x/y_spec.rb` |

## Request flow (example: a check runs)

1. `Monitoring::ScheduleDueChecksJob` runs every 5 seconds (`config/recurring.yml`).
2. It calls `Monitoring::ClaimDueChecks`, which claims due checks in one SQL statement and moves their `next_check_at`.
3. It enqueues `Monitoring::RunCheckJob` for each claimed id on the `checks` queue (one at a time per check).
4. The job calls `Monitoring::RunCheck`, which picks the checker from `Monitoring::Checkers`
   (`Checkers::HttpChecker` uses `Monitoring::Http::Client` and `Monitoring::TargetGuard`) and gets a `Monitoring::Outcome`.
5. `Monitoring::ApplyResult` saves a `CheckResult`, updates stats with `Monitoring::RecordStats` and moves the status with
   `Monitoring::StatusMachine`, in one transaction. It returns a `Monitoring::Transition`.
6. After commit, `Monitoring::BroadcastCheck` updates the monitors list live, and `Monitoring::Hooks` runs.
7. The hooks call `Incidents::OpenIncident` when the check went down and `Incidents::ResolveIncident` when it recovered.
   Both refresh the incident pages with `Incidents::BroadcastIncident`.
8. After each, `Alerting::Dispatch` creates one `AlertDelivery` per chosen channel and enqueues `Alerting::DeliverAlertJob`
   on the `alerts` queue. The job runs `Alerting::Deliver`, which sends through the channel class
   (`Alerting::Channels::EmailChannel` sends `AlertMailer`) and writes the timeline event.

## Deploy notes

- **Ping checks (spec 012):** the production image installs `iputils-ping`. Debian gives `ping` the `cap_net_raw`
  file capability, so it runs as the non-root `rails` user. The jobs container must keep the `NET_RAW` capability.
  Docker keeps it by default; do not drop it with `cap_drop`.

## Later

- `view_component` was added in spec 001 and `pundit` in spec 003.
- When the app grows large, consider Shopify's Packwerk to enforce domain boundaries.
