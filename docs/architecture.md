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

1. `Monitoring::ScheduleDueChecksJob` runs on a schedule (`config/recurring.yml`).
2. It uses `Checks::DueForRunQuery` to find checks that are due.
3. It enqueues `Monitoring::RunCheckJob` for each one.
4. The job calls `Monitoring::RunCheck`, which picks the checker for the check type.
5. The result is saved as a `CheckResult`.
6. If the check is down, `Incidents::OpenIncident` runs. If it is back up, `Incidents::ResolveIncident` runs.
7. Incident changes call `Alerting::Dispatch`, which enqueues `Alerting::DeliverAlertJob` per contact.

## Later

- Add the `view_component` gem before writing components, and `pundit` before writing policies.
- When the app grows large, consider Shopify's Packwerk to enforce domain boundaries.
