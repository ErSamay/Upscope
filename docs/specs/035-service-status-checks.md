# 035: Third-party service status checks

| | |
|---|---|
| **Status** | Ready |
| **Phase** | 6 |
| **Depends on** | 034 |
| **Domain** | Monitoring |

## Goal

A user watches the services their product depends on (GitHub, Stripe, Cloudflare, and others) as monitors.
Upscope reads the vendor's public status page and marks the monitor down when the vendor reports an outage,
optionally only for the components the user cares about. Alerts, incidents and status pages work as for any monitor.

## Out of scope

- Status pages that are not Atlassian Statuspage compatible (status.io, Instatus, custom pages). Not in v1. The format field makes them one parser class each later.
- Showing the vendor's incident text on our status pages. Not in v1 (the reason is shown in our incident only).
- Scraping HTML. Never: only the documented JSON endpoints.

## Source format

Atlassian Statuspage pages expose public JSON without authentication. Verified live on 2026-12-08 against
`https://www.githubstatus.com`:

| Endpoint | Fields used |
|---|---|
| `GET <base>/api/v2/status.json` | `page.name`, `page.url`, `status.indicator` (`none`, `minor`, `major`, `critical`), `status.description` |
| `GET <base>/api/v2/summary.json` | Top level keys `page`, `components`, `incidents`, `scheduled_maintenances`, `status`. Each component has `id`, `name`, `status`, `group`, `group_id`, `only_show_if_degraded` |

Component `status` values: `operational`, `degraded_performance`, `partial_outage`, `major_outage`, `under_maintenance`.
Any other value is treated as `unknown` (passes, with a note in details) so a new vendor value never causes a false alarm.

## User flow

1. New monitor, type picker card "Service status" (spec 011 registry).
2. Field "Service": a searchable select of the curated list (`config/service_providers.yml`) plus "Other Statuspage URL".
3. Choosing "Other": field "Status page URL" (for example `https://status.example.com`). On blur, the form calls a preview endpoint and shows the page name and its components, or "This page does not look like a Statuspage page."
4. "Fail when": `Major or critical outage` (default) or `Any reported problem`.
5. "Components": `All components` (default) or chosen ones (checkboxes from the preview, groups shown as headings).
6. Interval: 5 minutes or slower only (we poll other companies' servers; spec 031 plan minimum also applies).
7. Save. The monitor shows the vendor's status like any other. When it goes down, the incident reason reads "GitHub reports: Partial outage in Actions".

## Pages and UI

### Routes

```ruby
resource :service_status_preview, only: :show   # GET /service_status_preview?url=...
```

| Method | Path | Controller#action | Result |
|---|---|---|---|
| GET | `/service_status_preview` | `Dashboard::ServiceStatusPreviewsController#show` | Turbo Frame with page name and components, or the error |

Rate limited: 20 per minute per user.

### Copy

`config/locales/en/checks.en.yml` under `checks.types.service_status` and the form hints.

## Curated list

`config/service_providers.yml`: `key`, `name`, `url` (base URL), `format: statuspage_v2`, `icon` (a generic heroicon, no vendor logos).
Start with vendors whose pages the agent verifies return valid `status.json` at implementation time, for example GitHub,
Atlassian (Bitbucket), Cloudflare, Discord, DigitalOcean, Twilio, Vercel. Each URL is checked once by hand
(curl) during implementation and recorded in Implementation notes. A vendor that fails the check is left out.
Vendor names are plain text labels. No logos or trademarks.

## Data

No new tables. A new kind `service_status` in the registry with `target_kind: :url` (the base URL is the target,
validated by `UrlValidator`, so the SSRF rules of spec 004 apply).

`Check::Settings::ServiceStatus` (typed settings, spec 011):

| Setting | Type | Default | Rule |
|---|---|---|---|
| `provider_key` | string | nil | In the curated list, or nil for "Other" |
| `fail_on` | string | `"major"` | `major` or `any` |
| `component_ids` | array of strings | `[]` | Empty means all. Max 50. Each matches `\A[a-z0-9]{1,32}\z` |
| `component_names` | hash | `{}` | Id to name, saved from the preview for display when the vendor page is down |

`Check` validation for this kind: `interval_seconds >= 300`.

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Monitoring::Checkers::ServiceStatusChecker` | `app/services/monitoring/checkers/service_status_checker.rb` | Fetch, parse, decide, return an `Outcome` |
| `Monitoring::ServiceStatus::StatuspageV2` | `app/services/monitoring/service_status/statuspage_v2.rb` | Pure parser: JSON to a `Report` |
| `Monitoring::ServiceStatus::Report` | `app/models/monitoring/service_status/report.rb` | `Data.define(:page_name, :indicator, :description, :components)` |
| `Monitoring::ServiceStatus::Providers` | `app/models/monitoring/service_status/providers.rb` | Loads the YAML |
| `Dashboard::ServiceStatusPreviewsController` | `app/controllers/dashboard/service_status_previews_controller.rb` | Preview |

### `ServiceStatusChecker#call`

1. URL: `<target>/api/v2/summary.json` when `component_ids` is set, else `<target>/api/v2/status.json` (smaller).
2. Fetch with `Monitoring::Http::Client` (SSRF guard, redirects, timeouts, 1 MB cap; spec 005). Add `Accept: application/json`.
3. HTTP status not 200, or body not JSON, or required keys missing: `Outcome.fail(error_code: "status_source_unavailable")`.
   This means **we could not read the vendor's page**, not that the vendor is down. It still counts as a failure, so a
   status URL that stopped working is noticed, but the UI and alerts label it "Could not read status page", never "outage".
   The normal confirmation (two failures in a row, spec 005) filters out one-off errors.
4. Decide with the report:

   | `fail_on` | Components | Fails when |
   |---|---|---|
   | `major` | all | `indicator` is `major` or `critical` |
   | `any` | all | `indicator` is not `none` |
   | `major` | chosen | Any chosen component is `major_outage` or `partial_outage` |
   | `any` | chosen | Any chosen component is not `operational` and not `under_maintenance` |

   A chosen component id missing from the summary is ignored and listed in `details.missing_components`.
5. Failure: `Outcome.fail(error_code: "service_reported_outage", error_message: "#{page_name} reports: #{description}")`, where `description` names the failing components when chosen.
6. `response_time_ms` is recorded but the chart is hidden for this kind (it measures the vendor's status page, not the service).

New error codes in `Monitoring::ErrorCodes`: `service_reported_outage` ("Service reports an outage"), `status_source_unavailable` ("Could not read status page").

`under_maintenance` never fails a monitor: the vendor planned it.

## Edge cases

| Case | Expected behavior |
|---|---|
| Vendor moves their status page (301) | Followed by the client, up to 5 hops |
| Vendor page returns HTML (not Statuspage) | Preview shows the error. Checker fails with `status_source_unavailable` |
| `status.json` says `minor`, `fail_on: major` | Passes. Details store the description |
| Chosen component renamed by vendor | Ids are stable, still works. Name updates on next edit |
| Chosen component removed | Ignored, listed in `missing_components`. Detail page shows "1 chosen component no longer exists" |
| Base URL ends with `/` or `/api/v2` | Normalized to the base before saving |
| Statuspage page in trial (API off) | Non-200: `status_source_unavailable` |
| Private IP in "Other" URL | Rejected by `UrlValidator` and `TargetGuard` (spec 004, 005) |

## Security

- Same SSRF rules as HTTP monitors. The preview endpoint uses the same client and is rate limited.
- JSON is parsed with `JSON.parse` on at most 1 MB. Vendor strings are escaped in views and in alert messages (spec 017 escaping).

## Tests

| Spec file | What it proves |
|---|---|
| `spec/services/monitoring/service_status/statuspage_v2_spec.rb` | Parses fixtures (`spec/fixtures/files/statuspage/status_none.json`, `status_major.json`, `summary.json`), unknown values, missing keys |
| `spec/services/monitoring/checkers/service_status_checker_spec.rb` | Every row of the decision table, unavailable source, missing components (webmock) |
| `spec/models/check/settings/service_status_spec.rb` | Validations, interval minimum |
| `spec/models/monitoring/service_status/providers_spec.rb` | YAML valid, keys unique, URLs https |
| `spec/requests/dashboard/service_status_previews_spec.rb` | Preview success, error, blocked URL, rate limit |
| `spec/system/service_status_check_spec.rb` | Create a GitHub monitor with chosen components from a stubbed preview |

Fixtures are trimmed copies of the real shapes. No live network in tests.

## Done when

- [ ] Every task below is complete.
- [ ] In development, a monitor for a curated vendor shows "Up" with the vendor's description in details.
- [ ] All tests listed above exist and pass.
- [ ] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. Parser, report, fixtures. Specs.
2. Registry entry, settings class, checker, error codes. Specs.
3. Providers YAML (each URL verified by hand), preview endpoint. Specs.
4. Form partial with provider select, components and `fail_on`. System spec.

## Open questions

None.

## Implementation notes

None yet.
