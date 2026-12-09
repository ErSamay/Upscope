# 004: HTTP check: create, edit, list, delete

| | |
|---|---|
| **Status** | Done |
| **Phase** | 1 |
| **Depends on** | 003 |
| **Domain** | Monitoring |

## Goal

A user can add an HTTP(S) monitor, see it in a simple list, open its edit form, change it,
and delete it. Nothing runs the check yet. Spec 005 adds the engine.
The `checks` table is created here with every column the engine needs, so spec 005 adds no columns to it.

## Out of scope

- Running checks, statuses other than `pending`. Spec 005.
- Check detail page with stats. Spec 008. Until then, clicking a monitor opens its edit form.
- Search, filters, pause and resume, bulk actions, live status. Spec 009.
- Alert contacts on the form. Spec 007.
- Other check types and advanced HTTP settings. Specs 011 to 016.
- Plan limits (number of monitors, minimum interval). Spec 031.

## User flow

### Create

1. User clicks "Monitors" in the sidebar, sees the list (or empty state).
2. Clicks "New monitor". Opens `/monitors/new`.
3. Enters URL `https://example.com`. Friendly name fills itself with `example.com` if left empty.
4. Picks the interval (default 5 minutes) and timeout (default 30 seconds).
5. Clicks "Create monitor". Lands on `/monitors` with "Monitor created." The new row shows status "Not checked yet".

### Edit

1. Clicks a monitor name in the list. Opens `/monitors/:id/edit`.
2. Changes fields, clicks "Save changes". Lands on `/monitors` with "Monitor updated."

### Delete

1. On the edit page, clicks "Delete monitor" in the "Danger zone" card.
2. A modal asks "Delete {name}? Its history will be removed. This cannot be undone."
3. Clicks "Delete". Lands on `/monitors` with "Monitor deleted."

## Pages and UI

### Routes

In `config/routes/dashboard.rb`, inside the `authenticated :user` block:

```ruby
scope module: :dashboard do
  resources :checks, path: "monitors", except: :show
end
```

| Method | Path | Controller#action | Page or result |
|---|---|---|---|
| GET | `/monitors` | `Dashboard::ChecksController#index` | List |
| GET | `/monitors/new` | `Dashboard::ChecksController#new` | Form |
| POST | `/monitors` | `Dashboard::ChecksController#create` | Create |
| GET | `/monitors/:id/edit` | `Dashboard::ChecksController#edit` | Form |
| PATCH | `/monitors/:id` | `Dashboard::ChecksController#update` | Update |
| DELETE | `/monitors/:id` | `Dashboard::ChecksController#destroy` | Delete |

Route helpers are `checks_path`, `new_check_path`, `edit_check_path(check)`, `check_path(check)`.
Spec 008 adds `show`.

### Navigation

Add to `Dashboard::Navigation::ITEMS`, after Dashboard:
`Item.new(key: :monitors, label_key: "dashboard.nav.monitors", icon: "signal", path_helper: :checks_path)`.
Copy icon `signal` (spec 001 rule).

### List page (`index`)

- Title "Monitors". Page action: primary button "New monitor" (icon `plus`) to `new_check_path`.
- Table inside a card, 25 per page with `pagy` (offset), ordered by `name` (case insensitive), then `id`.

| Column | Content |
|---|---|
| Status | `Ui::StatusDotComponent` with the status label |
| Name | Name as a link to `edit_check_path`, URL below it in muted text, truncated |
| Type | Badge "HTTP" |
| Interval | "Every 5 min" style text (`Checks::IntervalLabel`) |

- Pagination below the table using `@pagy.series_nav`, styled with a small partial or component that matches the theme. Hide it when there is one page.
- Empty state: title "No monitors yet", body "Add a URL and Upscope will check it for you.", action "New monitor".

### Form (`new`, `edit`)

One partial `app/views/dashboard/checks/_form.html.erb`. Cards in this order:

| Card | Fields |
|---|---|
| Monitor | Type (read-only text "HTTP(S)" with a hint "More types are coming."), URL, Friendly name |
| Check settings | Interval (select), Timeout (select) |
| Danger zone (edit only) | Text and "Delete monitor" button (`variant: :danger`) that opens the delete modal |

| Field | Input | Rules | Hint |
|---|---|---|---|
| URL (`target`) | `url_field`, autofocus on new | Required. See URL rules | "The full address, starting with http:// or https://" |
| Friendly name (`name`) | `text_field` | Optional on input. Max 100 | "Shown in lists and alerts. Leave empty to use the domain." |
| Interval (`interval_seconds`) | `select` | One of the allowed values | "How often Upscope checks it." |
| Timeout (`timeout_seconds`) | `select` | One of the allowed values, and less than the interval | "How long to wait for a response before calling it a failure." |

Allowed values (constants on `Check`):

- `INTERVALS = [30, 60, 120, 300, 600, 900, 1800, 3600]` shown as "30 seconds", "1 minute", "2 minutes", "5 minutes", "10 minutes", "15 minutes", "30 minutes", "1 hour". Default `300`.
- `TIMEOUTS = [5, 10, 15, 30, 45, 60]` shown as "5 seconds" and so on. Default `30`.

Submit labels: "Create monitor" and "Save changes". A "Cancel" ghost button goes back to the list.

### Delete modal

`Ui::ModalComponent` with id `delete-check-modal`. Body text from Copy. Footer: "Cancel" (closes) and
"Delete" (`button_to check_path(check), method: :delete`, danger).

### Components and helpers

| Name | File | Used for |
|---|---|---|
| `Checks::IntervalLabel` | `app/models/checks/interval_label.rb` | `Checks::IntervalLabel.call(300)` returns "Every 5 min". Plain Ruby, used by list and later specs |
| `Ui::PaginationComponent` | `app/components/ui/pagination_component.rb` | Themed wrapper around `pagy` navigation. Renders nothing for one page |
| `Ui::TableComponent` | `app/components/ui/table_component.rb` | Card table with a `columns` list and `rows` slot. Used by every later list |

### Copy

`config/locales/en/checks.en.yml`. Model and attribute names under `activerecord`:

| Key | Text |
|---|---|
| `dashboard.nav.monitors` | Monitors |
| `activerecord.models.check` | Monitor |
| `activerecord.attributes.check.target` | URL |
| `activerecord.attributes.check.name` | Friendly name |
| `activerecord.attributes.check.interval_seconds` | Check interval |
| `activerecord.attributes.check.timeout_seconds` | Timeout |
| `dashboard.checks.create.success` | Monitor created. |
| `dashboard.checks.update.success` | Monitor updated. |
| `dashboard.checks.destroy.success` | Monitor deleted. |
| `dashboard.checks.form.delete_confirm` | Delete %{name}? Its history will be removed. This cannot be undone. |
| URL error: not http | must start with http:// or https:// |
| URL error: private | points to a private or local address, which Upscope cannot check |
| URL error: credentials | must not contain a username or password. Authentication comes in a later update |
| Timeout error | must be shorter than the check interval |

## Data

### Tables

`checks`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | bigint | no | | PK |
| `account_id` | bigint | no | | FK to `accounts`, indexed |
| `name` | string | no | | Max 100 |
| `kind` | string | no | `"http"` | Enum. Only `http` in this spec |
| `target` | string | no | | URL now. Host for later kinds. Max 2048 |
| `interval_seconds` | integer | no | `300` | In `INTERVALS` |
| `timeout_seconds` | integer | no | `30` | In `TIMEOUTS`, less than interval |
| `status` | string | no | `"pending"` | Enum from spec 000 §7.1 |
| `settings` | jsonb | no | `{}` | Per-kind settings (spec 000 §6) |
| `next_check_at` | timestamptz | yes | | Set on create. Used by spec 005 |
| `last_checked_at` | timestamptz | yes | | Spec 005 |
| `status_changed_at` | timestamptz | yes | | Spec 005 |
| `consecutive_failures` | integer | no | `0` | Spec 005 |
| `first_failure_at` | timestamptz | yes | | Spec 005. Start time of the current failure streak |
| `last_response_time_ms` | integer | yes | | Spec 005 |
| `created_at`, `updated_at` | timestamptz | no | | |

Indexes:

- `index_checks_on_account_id_and_name` on (`account_id`, `lower(name)`) for the list order. Not unique: two monitors may share a name.
- `index_checks_on_next_check_at_active` on (`next_check_at`) `WHERE status NOT IN ('paused', 'maintenance')`. Used by spec 005.
- `index_checks_on_account_id_and_status` on (`account_id`, `status`). Used by specs 009 and 010.

### Migrations

1. `CreateChecks`. New table, so `strong_migrations` has no concerns. Expression and partial indexes are allowed in `create_table` style with `t.index`.

### Models

`app/models/check.rb`:

| Part | Detail |
|---|---|
| Associations | `belongs_to :account` |
| Enums | `enum :kind, { http: "http" }, validate: true`. `enum :status, { pending: "pending", up: "up", verifying: "verifying", down: "down", paused: "paused", maintenance: "maintenance" }, validate: true` |
| Validations | `name` present, max 100. `target` present, max 2048, `url: true` (validator below). `interval_seconds` in `INTERVALS`. `timeout_seconds` in `TIMEOUTS`, less than `interval_seconds` |
| Normalization | `normalizes :target, with: ->(v) { v.strip }`. `normalizes :name, with: ->(v) { v.strip }` |
| Callbacks | `before_validation :default_name, on: :create` sets `name` to the URL host when blank. No other callbacks |
| Scopes | `ordered` = `order(Arel.sql("lower(name)"), :id)` |

`Account`: add `has_many :checks, dependent: :destroy`.

### URL rules (`UrlValidator`)

`app/validators/url_validator.rb`, used as `validates :target, url: true`:

1. Parses with `URI.parse`. Parse error is invalid.
2. Scheme must be `http` or `https`.
3. Host must be present.
4. No `userinfo` (no `user:pass@`).
5. Unless `ENV["ALLOW_PRIVATE_TARGETS"] == "true"`: if the host is `localhost`, ends in `.localhost`, `.local` or `.internal`, or is an IP literal in a private, loopback, link-local or reserved range, it is invalid.
   Host names are **not** resolved here. DNS is checked at run time by `Monitoring::TargetGuard` (spec 005).
6. IP range checks use one shared module `Monitoring::BlockedNetworks` in `app/models/monitoring/blocked_networks.rb`, with a `blocked?(ip)` method and the full list of ranges. Spec 005 reuses it.

Ranges in `Monitoring::BlockedNetworks` (IPv4 and IPv6): `0.0.0.0/8`, `10.0.0.0/8`, `100.64.0.0/10`, `127.0.0.0/8`, `169.254.0.0/16`, `172.16.0.0/12`, `192.0.0.0/24`, `192.0.2.0/24`, `192.168.0.0/16`, `198.18.0.0/15`, `198.51.100.0/24`, `203.0.113.0/24`, `224.0.0.0/4`, `240.0.0.0/4`, `255.255.255.255/32`, `::/128`, `::1/128`, `::ffff:0:0/96` (check the mapped IPv4 address instead), `64:ff9b::/96`, `fc00::/7`, `fe80::/10`, `ff00::/8`.

Add `ALLOW_PRIVATE_TARGETS=false` to `.env.example` with a comment: development and test only.

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Dashboard::ChecksController` | `app/controllers/dashboard/checks_controller.rb` | The six actions |
| `CheckPolicy` | `app/policies/check_policy.rb` | Permissions and scope |
| `Monitoring::CreateCheck` | `app/services/monitoring/create_check.rb` | Build, set first run time, save |
| `Monitoring::DestroyCheck` | `app/services/monitoring/destroy_check.rb` | Delete the check row |
| `UrlValidator` | `app/validators/url_validator.rb` | URL rules above |
| `Monitoring::BlockedNetworks` | `app/models/monitoring/blocked_networks.rb` | IP block list |

### `Monitoring::CreateCheck`

Input: `account`, `params`. Output: the check (saved or with errors).

1. `check = account.checks.new(params)`.
2. `check.next_check_at = Time.current + rand(0..check.interval_seconds).seconds` (jitter, spec 000 §7.2).
   Compute after assignment, so the chosen interval is used. If the interval is invalid, the save fails anyway.
3. `check.save` and return `check`.

### Update rule

On update, if `interval_seconds` changed, set `next_check_at` to `[current next_check_at, now + new interval].min`.
This keeps a shorter interval from waiting for the old, longer one. Put this in `Check#reschedule_for_new_interval`
called by the controller only when the interval changed. No callback.

### `Monitoring::DestroyCheck`

1. `check.destroy!`.
2. Raw results in `check_results` (spec 005) are not deleted. They have no foreign key, are never read
   without their check, and age out with their partition (spec 000 §9). Tables with a foreign key to
   `checks` use `on_delete: :cascade`.

### Controller

- `index`: `@pagy, @checks = pagy(:offset, policy_scope(Check).ordered, limit: 25)`.
- `new`: `@check = authorize Current.account.checks.new`.
- `create`: authorize a new check, then `Monitoring::CreateCheck`. On success redirect to `checks_path` with notice (303). On failure render `new` with status 422.
- `edit`, `update`, `destroy`: load with `Current.account.checks.find(params[:id])`, then `authorize`.
- Strong params: `params.expect(check: [:target, :name, :interval_seconds, :timeout_seconds])`.
  `kind` is not permitted. It is always `http` in this spec.
- Add `include Pagy::Method` to `Dashboard::BaseController`.

### Policy

| Action | Allowed |
|---|---|
| `index?`, `new?`, `create?`, `edit?`, `update?`, `destroy?` | `owner`, `admin`, `member` |
| `Scope#resolve` | `scope.where(account: context.account)` |

### Gems

| Gem | Group | Note |
|---|---|---|
| `pagy` | default | Latest 43.x. Its API changed in 43: use `Pagy::Method` and `pagy(:offset, ...)`. Follow the installed version's README |

## Edge cases

| Case | Expected behavior |
|---|---|
| URL `example.com` without scheme | Invalid: "must start with http:// or https://". No guessing |
| URL `http://127.0.0.1` or `http://localhost:3000` | Invalid "private" error, unless `ALLOW_PRIVATE_TARGETS=true` |
| URL `https://user:pass@site.com` | Invalid "credentials" error |
| URL with spaces around | Stripped before validation |
| Name blank, URL `https://www.example.com/path` | Name becomes `www.example.com` |
| Timeout 60 with interval 30 | Invalid timeout |
| Tampered `kind=ping` in params | Ignored (not permitted) |
| Another account's monitor id in edit, update, destroy | 404 |
| Deleting a monitor | Row gone. List shows the rest |

## Security

- Account scoping and `CheckPolicy` on every action. Another account's record is 404.
- `UrlValidator` blocks obvious private targets at save time. The real SSRF guard runs at check time (spec 005).
- Strong params with `params.expect`. `kind`, `status` and scheduling columns are never user input.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/check_spec.rb` | Validations, enums, default name, normalization, `ordered`, `reschedule_for_new_interval` |
| `spec/validators/url_validator_spec.rb` | Each URL rule, including IPv6 literals and the env override |
| `spec/models/monitoring/blocked_networks_spec.rb` | Each listed range blocked, a public IP allowed, IPv4-mapped IPv6 handled |
| `spec/models/checks/interval_label_spec.rb` | Every value in `INTERVALS` |
| `spec/services/monitoring/create_check_spec.rb` | Saves with jitter inside `0..interval`. Invalid input returns unsaved check with errors |
| `spec/services/monitoring/destroy_check_spec.rb` | Removes the check |
| `spec/policies/check_policy_spec.rb` | Roles and scope |
| `spec/components/ui/table_component_spec.rb` | Columns and rows |
| `spec/components/ui/pagination_component_spec.rb` | Hidden for one page, links for many |
| `spec/requests/dashboard/checks_spec.rb` | Every action: success, invalid (422), not logged in (redirect), other account (404). `kind` not permitted |
| `spec/system/checks_crud_spec.rb` | Create, see in list, edit, delete through the modal |

Factory: `spec/factories/checks.rb` with `account`, a unique `target` (`https://site-N.example.com`) and defaults.

## Done when

- [x] Every task below is complete.
- [x] "Monitors" appears in the sidebar and is active on these pages.
- [x] A user can create, list, edit and delete an HTTP monitor in the browser.
- [x] New monitors have `status = pending` and a `next_check_at` within one interval from now.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. `Monitoring::BlockedNetworks` and `UrlValidator`, with specs.
2. `CreateChecks` migration and `Check` model, with spec. `Account has_many :checks`. Factory.
3. `Checks::IntervalLabel`, with spec.
4. `CheckPolicy`, with spec.
5. `Monitoring::CreateCheck`, `Monitoring::DestroyCheck`, with specs.
6. Add `pagy`. `Ui::TableComponent`, `Ui::PaginationComponent`, with specs.
7. Routes, navigation item and icon, `Dashboard::ChecksController`, views, copy. Request spec.
8. Delete modal. System spec.

## Open questions

None.

## Implementation notes

- `pagy` 43.8.9. `Dashboard::BaseController` includes `Pagy::Method`. `Ui::PaginationComponent` wraps
  `@pagy.series_nav(aria_label:)`, themed by `app/assets/stylesheets/components/pagination.css` (imported from
  `application.tailwind.css`, uses `@apply` with the design tokens).
- **Routes:** `resources :checks` sits in `config/routes/dashboard.rb` outside the `authenticated :user` block.
  Inside it, a logged-out visitor gets a 404 (no route matches), while this spec's tests ask for a redirect.
  Outside it, `Dashboard::BaseController#authenticate_user!` redirects to `/login`.
- The `(account_id, lower(name))` index is written as `"account_id, lower((name)::text)"`, the form PostgreSQL dumps back.
  `account_id` has no single-column index; this one covers it.
- `UrlValidator` uses `URI#hostname` (IPv6 literals without brackets) and adds a `url_invalid` error
  ("is not a valid URL") for text that does not parse or has no host. The spec listed only the other three messages.
- `CheckPolicy` also checks that a `Check` record belongs to `context.account`, as a second line of defense
  behind loading through `Current.account`.
- `Checks::IntervalLabel.duration(seconds)` gives the select labels ("5 minutes"). 3600 shows as "Every hour" in the list.
- `Ui::TableComponent::CELL` is the class for each `<td>`, so later lists match.
- The delete modal shows `name_was`, so a failed rename does not change the name in the confirm text.
- `annotaterb` runs on `db:migrate` and adds schema comments to models, specs and factories. This is the project setup.
