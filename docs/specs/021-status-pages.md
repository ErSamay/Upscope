# 021: Status page builder and public page

| | |
|---|---|
| **Status** | Done |
| **Phase** | 4 |
| **Depends on** | 020 |
| **Domain** | StatusPages |

## Goal

A user builds a public status page from chosen monitors and shares its link. Visitors see the overall
state, each service's status, a 90-day uptime bar and recent incidents. The page stays fast under
heavy traffic (outages bring visitors) and never exposes private monitor details.

## Privacy rule

Public pages show **only** the display name, status, uptime and incident times of each monitor.
Never the target URL, IP, error messages, response bodies or the monitor's internal name if a display name is set.

## Out of scope

- Logo, colors, theme, layout options, custom domain, password, noindex. Spec 022.
- Email subscribers. Spec 023.
- Maintenance notices on the page. Spec 024.
- Manual announcements and incident updates written by humans. Not in v1.
- Monitor groups on the page. Spec 025.
- Response time charts on public pages. Not in v1.

## User flow

### Build

1. Sidebar "Status pages". Empty state: "Show your users what is up" and "New status page".
2. `/status_pages/new`: Name, Page address (`APP_HOST/status/` + slug, filled from the name), Monitors picker.
3. Picker: a search box over the account's monitors, results with "Add". Added monitors show in an ordered list with a display name field (placeholder = monitor name), up and down arrows to reorder, and "Remove".
4. Toggles: "Show uptime percentages" (on), "Show recent incidents" (on).
5. "Create status page". Lands on the list with "Status page created." and a "View page" link.

### Visit

1. A visitor opens `https://APP_HOST/status/acme`.
2. Banner: "All systems operational" (green), "Partial outage" (amber), or "Major outage" (red).
3. A list of services: display name, status text, 90 bars (one per day), 90-day uptime percent.
4. "Past incidents" for the last 14 days: date, service, "Down for 12m", or "Ongoing".
5. Footer: "Last updated {time} · Powered by Upscope". The page refreshes itself every 60 seconds.

## Pages and UI

### Routes

Dashboard (`config/routes/dashboard.rb`), inside the dashboard scope:

```ruby
namespace :status_pages do
  resource :monitor_search, only: :show
end
resources :status_pages, except: :show
```

Public (`config/routes/public.rb`):

```ruby
scope module: :public do
  get "/status/:slug", to: "status_pages#show", as: :public_status_page,
      constraints: { slug: /[a-z0-9](?:[a-z0-9-]{1,48}[a-z0-9])?/ }
end
```

| Method | Path | Controller#action | Result |
|---|---|---|---|
| GET | `/status_pages` | `Dashboard::StatusPagesController#index` | List |
| GET | `/status_pages/new` | `#new` | Builder |
| POST | `/status_pages` | `#create` | |
| GET | `/status_pages/:id/edit` | `#edit` | Builder |
| PATCH | `/status_pages/:id` | `#update` | |
| DELETE | `/status_pages/:id` | `#destroy` | Confirm modal |
| GET | `/status_pages/monitor_search?q=` | `Dashboard::StatusPages::MonitorSearchesController#show` | Turbo Frame with search results for the picker |
| GET | `/status/:slug` | `Public::StatusPagesController#show` | Public page |

Navigation: `Item.new(key: :status_pages, label_key: "dashboard.nav.status_pages", icon: "rectangle-stack", path_helper: :status_pages_path)`, after Incidents. Copy icon `rectangle-stack`, `arrow-up`, `arrow-down`, `arrow-top-right-on-square`.

### Builder details

- One form with nested `status_page_checks_attributes` (`accepts_nested_attributes_for`, `allow_destroy: true`).
- Picker: Stimulus `status-pages--monitor-picker`. Search input loads `monitor_search` into a frame (300 ms debounce, `ui--auto-submit`). "Add" appends a row from a `<template>` with the check id, name and a hidden `position`. Reorder buttons swap rows and renumber positions. "Remove" marks `_destroy`.
- Already added monitors are hidden from results.
- Max 100 monitors per page. The server validates; the picker disables "Add" at 100.
- Slug field: prefix text `APP_HOST/status/`, auto-filled from the name until the user edits it (Stimulus `status-pages--slug`).

### List page

Table: name, public link (opens in a new tab), monitors count, created. Row menu: View page, Edit, Delete.

### Public page

- Layout `app/views/layouts/public.html.erb`: no app chrome, no Devise, no dashboard JavaScript beyond Turbo and `ui--auto-refresh`. Dark theme tokens from spec 001 (themes come in 022).
- Title tag: "{page name} status".
- Banner from `StatusPages::OverallStatus` (below), with icon and color.
- Services list, in position order. Each row:

| Part | Content |
|---|---|
| Name | Display name, or monitor name when blank |
| Status | "Operational" (up, pending), "Down" (down), "Degraded" (verifying), "Paused" (paused, muted), from `StatusPages::ServiceStatus` |
| Bar | `Checks::UptimeBarComponent` (spec 008) with 90 days, in the **account** timezone |
| Uptime | 90-day percent, when "Show uptime percentages" is on |

- "Past incidents" (when on): incidents of the page's monitors that overlap the last 14 days, newest first, max 20, grouped by day in the account timezone:
  "{display name}: down for {duration}" or "{display name}: ongoing since {time}". No causes.
- Empty incidents: "No incidents in the last 14 days."
- Footer: last updated time (server render time, account timezone, with zone), "Powered by Upscope" linking to the product site URL `PRODUCT_URL` env (default `APP_HOST`).
- `ui--auto-refresh` every 60 seconds.

### Overall status (`StatusPages::OverallStatus`)

Over the page's monitors that are not paused:

| Condition | Banner |
|---|---|
| No active monitors | "No services to show" (muted) |
| None `down` or `verifying` | "All systems operational" (up) |
| All active monitors `down` | "Major outage" (down) |
| Otherwise | "Partial outage" (warn) |

### Copy

`config/locales/en/status_pages.en.yml`: dashboard texts, banners, service statuses, footer, empty states, slug errors.

## Data

### Tables

`status_pages`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | bigint | no | | PK |
| `account_id` | bigint | no | | FK, cascade, indexed |
| `name` | string | no | | Max 100 |
| `slug` | string | no | | Unique (global). 3 to 50 chars, `a-z`, `0-9`, `-`, not starting or ending with `-` |
| `show_uptime` | boolean | no | `true` | |
| `show_incidents` | boolean | no | `true` | |
| `created_at`, `updated_at` | timestamptz | no | | |

`status_page_checks`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | bigint | no | | PK |
| `status_page_id` | bigint | no | | FK, cascade |
| `check_id` | bigint | no | | FK, cascade, indexed |
| `display_name` | string | yes | | Max 100 |
| `position` | integer | no | `0` | |
| `created_at`, `updated_at` | timestamptz | no | | |

Unique index (`status_page_id`, `check_id`). Index (`status_page_id`, `position`).

### Models

- `StatusPage`: `belongs_to :account`, `has_many :status_page_checks, -> { order(:position, :id) }, dependent: :delete_all, inverse_of: :status_page`, `has_many :checks, through: :status_page_checks`.
  `accepts_nested_attributes_for :status_page_checks, allow_destroy: true`. Validations: name, slug format, slug unique (case insensitive, also a unique index on `lower(slug)`), slug not in `RESERVED_SLUGS` (`admin`, `api`, `app`, `status`, `www`, `login`, `signup`, `help`, `docs`, `assets`), at most 100 checks, every check belongs to the same account.
- `StatusPageCheck`: `belongs_to :status_page`, `:check`. `public_name` returns `display_name.presence || check.name`.
- `Check`: `has_many :status_page_checks` (cascade by FK).

`normalizes :slug, with: ->(v) { v.to_s.strip.downcase }`.

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Dashboard::StatusPagesController` | `app/controllers/dashboard/status_pages_controller.rb` | CRUD |
| `Dashboard::StatusPages::MonitorSearchesController` | `app/controllers/dashboard/status_pages/monitor_searches_controller.rb` | Picker results (reuses `Checks::FilterQuery`, 20 results) |
| `Public::StatusPagesController` | `app/controllers/public/status_pages_controller.rb` | Public page |
| `StatusPages::PublicView` | `app/models/status_pages/public_view.rb` | Builds everything the public page shows, with a fixed number of queries |
| `StatusPages::OverallStatus` | `app/models/status_pages/overall_status.rb` | Banner logic |
| `StatusPages::ServiceStatus` | `app/models/status_pages/service_status.rb` | Check status to public status |
| `Checks::BulkDailyUptimeQuery` | `app/queries/checks/bulk_daily_uptime_query.rb` | Daily uptime for many checks: one incidents query and one pauses query, then `UptimeCalculator` per check with preloaded data |
| `StatusPagePolicy` | `app/policies/status_page_policy.rb` | `owner`, `admin`, `member` for all actions. Scope by account |

### `Public::StatusPagesController#show`

- Inherits `ActionController::Base` directly (not `ApplicationController`, to skip `allow_browser` and anything dashboard related). Uses `layout "public"`.
- `rate_limit to: 120, within: 1.minute, store: RATE_LIMIT_STORE, with: -> { head :too_many_requests }`.
- Finds by slug (`StatusPage.find_by!(slug:)`, 404 page when missing).
- Caching:
  - `StatusPages::PublicView` result is rendered inside `cache [status_page, status_page.cache_version_for_public, (Time.current.to_i / 30)]`, so a page is rebuilt at most every 30 seconds or when it changes.
  - `cache_version_for_public` = `[updated_at, checks.maximum(:status_changed_at), status_page_checks.maximum(:updated_at)]` in one query.
  - HTTP: `expires_in 30.seconds, public: true` so a CDN or browser may cache too.
- Time zone for rendering: `Time.use_zone(status_page.account.timezone)`.

### `StatusPages::PublicView`

Queries: page and its rows with checks (2), bulk daily uptime for 90 days (2), past incidents (1). Exposes `services`, `overall`, `incidents`, `updated_at`.
90-day percent per service comes from the same preloaded data (sum of the daily values weighted by monitored time, not an average of percents).

## Edge cases

| Case | Expected behavior |
|---|---|
| Slug `Acme Status` typed by user | Normalized and validated: invalid (space). The auto-fill uses `parameterize` so this only happens when typed |
| Slug taken by another account | "is already taken" |
| Slug `admin` | Reserved error |
| Monitor deleted that was on a page | Row cascades away. Page shows the rest |
| Page with all monitors paused | Banner "No services to show" |
| Monitor created 10 days ago | First 80 bars "No data" |
| 10,000 visitors in a minute during an outage | Fragment cache plus HTTP cache. Each IP limited to 120 per minute |
| Unknown slug | 404 with a simple public 404 page in the public layout |
| Picker search with another account's monitor id posted | Validation error "must belong to your account" |

## Security

- Privacy rule above. Tests assert the target URL and error messages never appear in the public HTML.
- Public controller is separate from the dashboard, no session use.
- Rate limited. Slug constraint rejects odd paths before any query.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/status_page_spec.rb` | Slug rules, reserved, unique, max 100 checks, same-account checks, nested attributes |
| `spec/models/status_page_check_spec.rb` | `public_name` |
| `spec/models/status_pages/overall_status_spec.rb` | Every banner row |
| `spec/models/status_pages/service_status_spec.rb` | Every mapping |
| `spec/queries/checks/bulk_daily_uptime_query_spec.rb` | Same numbers as `DailyUptimeQuery` per check, fixed query count |
| `spec/models/status_pages/public_view_spec.rb` | Services, incidents window, weighted 90-day percent, query count |
| `spec/requests/dashboard/status_pages_spec.rb` | CRUD, reorder positions saved, remove, other account 404, policy |
| `spec/requests/dashboard/status_pages/monitor_searches_spec.rb` | Results scoped, excludes added ids |
| `spec/requests/public/status_pages_spec.rb` | 200 for slug, 404 unknown, **no target URL or error text in body**, cache headers, rate limit |
| `spec/system/status_page_builder_spec.rb` | Create page, add 3 monitors, reorder, open public page, see banner and order |

## Done when

- [x] Every task below is complete.
- [x] A status page built in development shows real statuses and bars at `/status/<slug>`.
- [x] Public HTML never contains a target, IP or error message (test).
- [x] The public page renders with a fixed number of queries and is cached for 30 seconds.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. Migrations and models, with specs.
2. `BulkDailyUptimeQuery`, `OverallStatus`, `ServiceStatus`, `PublicView`, with specs.
3. Dashboard controller, policy, navigation, list, builder form, picker and slug Stimulus controllers, search controller. Request specs.
4. Public layout, controller, view, caching, rate limit, 404. Request spec with the privacy test.
5. System spec.

## Open questions

None.

## Implementation notes

- Migrations `20261210200601` (`status_pages`, unique index on `lower(slug)`) and `20261210200602` (`status_page_checks`).
- The picker sets the results frame's `src` itself (300 ms debounce) instead of `ui--auto-submit`: a search form cannot
  sit inside the builder form. New rows are filled through DOM properties, never HTML strings, so names stay text.
- `Checks::BulkDailyUptimeQuery` reuses `Monitoring::BulkUptime` (2 queries). The 90-day percent is the calculator's
  percent over the whole window, which is the monitored-time weighted value.
- `StatusPages::PublicView` runs 5 queries after the page is loaded: rows, their checks, incidents, pauses, past incidents.
- `cache_version_for_public` also includes the row count, so removing a monitor rebuilds the page at once.
- `StatusPages::ServiceStatus` already maps `maintenance` to "Under maintenance" for spec 024.
- The public layout loads the normal import map; only controllers named on the page (`ui--auto-refresh`) run.
- `Ui::DropdownItemComponent` gained `new_tab:` for "View page".
- A shared `count_queries` helper lives in `spec/support/query_counter.rb`.
