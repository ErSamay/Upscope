# 030: Public REST API and API keys

| | |
|---|---|
| **Status** | Done |
| **Phase** | 6 |
| **Depends on** | 029 |
| **Domain** | Accounts / Monitoring |

## Goal

Owners and admins create API keys on the "Integrations & API" page. A key is shown once. With it, a script
or another tool lists, creates, edits, pauses and deletes monitors, and reads incidents, alert channels and
status pages over a versioned JSON API at `/api/v1`. Keys can be read-only, are rate limited, and can be revoked.

## Out of scope

- OAuth apps and per-user tokens. Not in v1.
- Creating alert channels, status pages, maintenance windows or SLA policies through the API. Not in v1 (read-only where listed).
- Outbound events. Webhooks cover them (spec 018).
- CORS and browser use of keys. The API is server to server. No `rack-cors`.
- Client SDKs. Not in v1.

## User flow

### Create a key

1. Sidebar "Integrations & API". Below the channel cards (spec 017), a card "API keys" with "Create API key".
2. Modal: Name (required, for example "Terraform"), Access (`Read only` or `Read and write`), "Create".
3. The modal switches to "Copy your key now. You will not see it again." with the full key, a copy button and "Done".
4. The list shows: name, access, key prefix (`ups_live_8f3k...`), created by, created, last used ("Never" or relative time), "Revoke".
5. "Revoke" opens a confirm modal. A revoked key stops working at once and is shown greyed with "Revoked {date}".

### Use a key

```
curl https://app.upscope.example/api/v1/monitors \
  -H "Authorization: Bearer ups_live_8f3k..."
```

A link "API reference" on the card opens `/integrations/api`, an in-app page that documents every endpoint below.

## Pages and UI

### Routes

Dashboard (login required):

```ruby
resources :api_keys, only: %i[create destroy]
resource :api_reference, only: :show, path: "integrations/api"
```

| Method | Path | Controller#action | Result |
|---|---|---|---|
| POST | `/api_keys` | `Dashboard::ApiKeysController#create` | Creates, responds with a Turbo Stream that shows the key once |
| DELETE | `/api_keys/:id` | `#destroy` | Revokes (sets `revoked_at`). Rows are kept for the "last used" history |
| GET | `/integrations/api` | `Dashboard::ApiReferencesController#show` | Static reference page |

API, in the existing `config/routes/api.rb` (already drawn by `draw :api`; replace its example comment):

```ruby
namespace :api, defaults: { format: :json } do
  namespace :v1 do
    resources :monitors, controller: "checks", only: %i[index show create update destroy] do
      resource :pause, only: %i[create destroy], module: :checks
      resources :incidents, only: :index, module: :checks
    end
    resources :incidents, only: %i[index show]
    resources :alert_channels, only: %i[index show]
    resources :status_pages, only: %i[index show]
    resource :account, only: :show
  end
end
```

| Method | Path | Access | Result |
|---|---|---|---|
| GET | `/api/v1/monitors` | read | List. Filters `status`, `kind`, `q`, `group_id`, `tag` (same rules as `Checks::FilterQuery`, spec 009 and 025) |
| GET | `/api/v1/monitors/:id` | read | One monitor with `uptime` for 24h, 7d, 30d |
| POST | `/api/v1/monitors` | write | Create |
| PATCH | `/api/v1/monitors/:id` | write | Update |
| DELETE | `/api/v1/monitors/:id` | write | Delete. 204 |
| POST | `/api/v1/monitors/:id/pause` | write | Pause. 200 with the monitor |
| DELETE | `/api/v1/monitors/:id/pause` | write | Resume. 200 with the monitor |
| GET | `/api/v1/monitors/:monitor_id/incidents` | read | Incidents of one monitor |
| GET | `/api/v1/incidents` | read | All incidents. Filter `state` (`open`, `resolved`), `since` (ISO 8601) |
| GET | `/api/v1/incidents/:id` | read | One incident with its events |
| GET | `/api/v1/alert_channels` and `/:id` | read | Channels without secrets: `id`, `kind`, `name`, `enabled`, events |
| GET | `/api/v1/status_pages` and `/:id` | read | `id`, `name`, `slug`, `public_url`, monitor ids. Never the password digest |
| GET | `/api/v1/account` | read | Workspace name, timezone, plan key (spec 031 fills it, `"free"` until then), usage counts |

The URL says `monitors` because that is the word users know (ADR 0001). Code still says `Check`.

### Copy

`config/locales/en/api_keys.en.yml`: card texts, modal texts, access names, revoke confirm.
The reference page is an ERB view `app/views/dashboard/api_references/show.html.erb` with code samples.
API error messages are English strings from `config/locales/en/api.en.yml`.

## API rules

### Authentication

- Header `Authorization: Bearer <key>`. No query string keys (they leak into logs).
- Missing, unknown, revoked or malformed key: 401 `unauthorized`.
- Read-only key on a write endpoint: 403 `forbidden`.
- A key belongs to an account. All data is scoped to `Current.account`. Another account's id: 404.

### Key format

`ups_live_` + `SecureRandom.base58(32)`. In development and test the prefix is `ups_test_`.
Stored: `token_digest = OpenSSL::Digest::SHA256.hexdigest(key)` and `token_prefix = key[0, 16]` for display.
Lookup: digest the incoming key, `ApiKey.active.find_by(token_digest:)`. A unique index on the digest makes it one indexed query.
SHA-256 without a salt is right here: the key has 190 bits of randomness, so there is nothing to brute force.

### Responses

- JSON built with `jbuilder` (already in the Gemfile). Views in `app/views/api/v1/`.
- Times are ISO 8601 in UTC (`2026-12-08T10:00:00Z`).
- Ids are integers.
- Lists: `{ "data": [...], "meta": { "page": 1, "per_page": 25, "total": 130, "next_page": 2 } }`. Query `page`, `per_page` (max 100). Pagy offset paginator.
- One record: `{ "data": { ... } }`.
- Errors: `{ "error": { "code": "validation_failed", "message": "...", "details": { "interval_seconds": ["is not included in the list"] } } }`.

| Status | `code` |
|---|---|
| 400 | `bad_request` (malformed JSON, missing root key) |
| 401 | `unauthorized` |
| 403 | `forbidden` (read-only key, or plan gate from spec 031) |
| 404 | `not_found` |
| 422 | `validation_failed` |
| 429 | `rate_limited`, with `Retry-After` |

### Monitor object

```json
{
  "id": 42, "name": "Website", "kind": "http", "target": "https://example.com",
  "interval_seconds": 60, "timeout_seconds": 30, "status": "up",
  "last_checked_at": "2026-12-08T10:00:00Z", "last_response_time_ms": 182,
  "settings": { "method": "GET" }, "group_id": null, "tags": ["prod"],
  "alert_channel_ids": [3, 5], "created_at": "...", "updated_at": "..."
}
```

- `settings` is the typed settings hash of the kind (spec 011). Secret settings (basic auth password, header values marked secret, spec 016) are never returned; they show as `"[FILTERED]"`.
- `show` adds `"uptime": { "24h": 99.982, "7d": 100.0, "30d": 99.9 }` from `Monitoring::BulkUptime` (spec 009). No data is `null`.

### Create and update body

`{ "monitor": { "name", "kind", "target", "interval_seconds", "timeout_seconds", "settings": {...}, "group_id", "tags": [], "alert_channel_ids": [] } }`.

- Permitted keys per kind come from the settings class (`settings_class.attribute_names`), same as the dashboard form.
- `kind` is accepted on create only. On update it is ignored.
- `alert_channel_ids` and `group_id` are filtered to the account. Unknown ids: 422 with details.
- Create goes through `Monitoring::CreateCheck` and update through the same code path as the dashboard (including `reschedule_for_new_interval`). No API-only business logic.

### Rate limits

| Who | Limit | Key |
|---|---|---|
| Valid key | 120 requests per minute | `api_key.id` |
| Failed authentication | 20 per minute | IP |

Rails `rate_limit` (verified in actionpack 8.1.4.1: `rate_limit(to:, within:, by:, with:, store:, name:, scope:)`).
`with:` renders the 429 JSON and sets `Retry-After: 60`. Store: `RATE_LIMIT_STORE` (spec 002).

## Data

### Tables

`api_keys`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | bigint | no | | PK |
| `account_id` | bigint | no | | FK, `on_delete: :cascade`, indexed |
| `created_by_id` | bigint | yes | | FK to `users`, `on_delete: :nullify` |
| `name` | string | no | | Max 100 |
| `access` | string | no | `"read"` | Enum `read`, `write` (write includes read) |
| `token_digest` | string | no | | Unique index |
| `token_prefix` | string | no | | First 16 characters |
| `last_used_at` | timestamptz | yes | | |
| `revoked_at` | timestamptz | yes | | |
| `created_at`, `updated_at` | timestamptz | no | | |

### Migrations

1. `CreateApiKeys`. New table.

### Models

`ApiKey`: `belongs_to :account`, `belongs_to :created_by, class_name: "User", optional: true`. Scopes `active` (`revoked_at IS NULL`).
`self.generate(account:, name:, access:, created_by:)` returns `[api_key, raw_key]`. The raw key is never stored or logged.
`touch_last_used!`: `update_column(:last_used_at, now)` only when `last_used_at` is nil or older than 1 minute (no write per request).
Validation: at most 20 active keys per account.

`Account`: `has_many :api_keys, dependent: :delete_all` (the database cascades anyway).

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Api::V1::BaseController` | `app/controllers/api/v1/base_controller.rb` | `< ActionController::API`. Authenticate, set `Current`, rate limits, error rendering, Pagy |
| `Api::V1::ChecksController` | `app/controllers/api/v1/checks_controller.rb` | Monitor actions |
| `Api::V1::Checks::PausesController` | `app/controllers/api/v1/checks/pauses_controller.rb` | Pause and resume through `Monitoring::PauseCheck`, `ResumeCheck` |
| `Api::V1::Checks::IncidentsController`, `IncidentsController`, `AlertChannelsController`, `StatusPagesController`, `AccountsController` | `app/controllers/api/v1/` | Read endpoints |
| `Api::Authenticator` | `app/services/api/authenticator.rb` | Bearer parsing, digest lookup, returns `ApiKey` or nil |
| `Api::CheckParams` | `app/services/api/check_params.rb` | Builds permitted params per kind (shared rule with the dashboard form) |
| `Dashboard::ApiKeysController` | `app/controllers/dashboard/api_keys_controller.rb` | Create and revoke |
| `ApiKeyPolicy` | `app/policies/api_key_policy.rb` | `owner`, `admin` |

### `Api::V1::BaseController`

1. `include Pagy::Method`.
2. `before_action :authenticate!`: `Api::Authenticator.new(request.authorization).call`. Nil: count a failed attempt (rate limit by IP, `name: "api-auth-fail"`), render 401.
3. Set `Current.account = api_key.account`, `Current.api_key = api_key` (add `api_key` to `Current`), `Current.user = nil`.
4. `rate_limit to: 120, within: 1.minute, by: -> { Current.api_key.id }, name: "api"` declared after the authenticate callback, so `Current.api_key` is set when it runs.
5. `before_action :require_write!, unless: -> { request.get? || request.head? }`.
6. `after_action { Current.api_key.touch_last_used! }`.
7. `rescue_from ActiveRecord::RecordNotFound` (404), `ActionController::ParameterMissing` and `ActionDispatch::Http::Parameters::ParseError` (400), `Plans::LimitReached` (403, added in spec 031).
8. Records load only through `Current.account` (spec 000 §5). Pundit is not used here: access is the key's account plus the read or write check. `verify_authorized` is not included.

### Logging

`Authorization` is not logged by Rails. Add `:authorization` to `filter_parameters` anyway (it filters the param if someone sends it in the body). Logs are tagged with `api_key_id`.

## Edge cases

| Case | Expected behavior |
|---|---|
| `Authorization: Bearer` with a revoked key | 401 |
| `Authorization: Basic ...` | 401 |
| Read key does `DELETE /monitors/1` | 403, nothing deleted |
| Monitor id of another account | 404 |
| Create with `kind: "nope"` | 422 `kind` error. Never `constantize` before validation (spec 011 rule) |
| `per_page=1000` | Clamped to 100 |
| `page=9999` | Empty `data`, `next_page: null` |
| JSON body is not valid JSON | 400 `bad_request` |
| User who created the key is removed from the workspace | Key keeps working (it belongs to the account). Card shows "created by" as "Former member" |
| Account deleted | Keys cascade. 401 afterwards |
| 21st active key | 422 "You can have at most 20 active keys." |
| Same key used by 3 servers at 200 requests per minute total | 429 after 120, with `Retry-After` |

## Security

- Only a SHA-256 digest is stored. The raw key is shown once, in the Turbo Stream response of `create`, and is not kept in the flash or session.
- The response that shows the key has `Cache-Control: no-store`.
- `ActionController::API` has no cookies and no CSRF. Session cookies do not authenticate API calls.
- Secrets in settings and channels are never serialized. One test per serializer asserts this.
- Strong params on every write. Ids in the body are scoped to the account.
- Brakeman clean.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/api_key_spec.rb` | Generate returns a raw key and stores only digest and prefix, `active` scope, 20 key limit, `touch_last_used!` throttling |
| `spec/services/api/authenticator_spec.rb` | Valid, revoked, unknown, malformed, Basic scheme |
| `spec/requests/dashboard/api_keys_spec.rb` | Create shows the key once, revoke, member gets 404 (policy), other account 404 |
| `spec/requests/api/v1/checks_spec.rb` | Every action, filters, pagination, read key 403 on writes, other account 404, settings secrets filtered, 422 shape |
| `spec/requests/api/v1/checks/pauses_spec.rb` | Pause and resume |
| `spec/requests/api/v1/incidents_spec.rb`, `alert_channels_spec.rb`, `status_pages_spec.rb`, `accounts_spec.rb` | Shapes, scoping, no secrets |
| `spec/requests/api/v1/rate_limit_spec.rb` | 121st request is 429 with `Retry-After`, failed auth limit by IP (use a memory store in the test) |
| `spec/system/api_keys_spec.rb` | Create a key, copy text visible once, revoke |

## Done when

- [x] Every task below is complete.
- [x] Every route in "Routes" works as described.
- [x] `curl` with a key created in the UI lists the seeded monitors in development.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. Migration and `ApiKey` model. Spec.
2. `Api::Authenticator`, `Current.api_key`, `Api::V1::BaseController` with errors and rate limits. Specs.
3. Monitors endpoints, `Api::CheckParams` shared with the dashboard form, jbuilder views. Specs.
4. Pause, incidents, channels, status pages, account endpoints. Specs.
5. API keys card, modal, revoke, policy. Request spec.
6. Reference page `/integrations/api`. System spec.

## Open questions

None.

## Implementation notes

- Migration `20261210200628` (`api_keys`).
- `Monitoring::UpdateCheck` holds the update path (assign without kind, reschedule on a new interval, save, sync
  channels). The dashboard checks controller and the API both call it. `Api::CheckParams::FIELDS` is the permitted
  list for both; the API maps `group_id` to `check_group_id` and `tags` to `tag_names`.
- The API `tag` filter takes a tag name; `Checks::FilterQuery` takes an id, so the controller looks the id up.
  An unknown tag gives an empty list.
- Secret settings show as `[FILTERED]` under their key in `settings` (`Api::Format.check_settings`).
- Failed authentication is counted by IP in `RATE_LIMIT_STORE` by hand, so only failures count. After 20 in a
  minute, every request from that IP gets 429 until the minute ends.
- A member who calls the API key actions gets the dashboard's usual forbidden answer (redirect with an alert), not 404.
  Every other place in the dashboard does the same for a policy denial.
- The API reference page is open to owners, admins and members; it is documentation only.
- The "Done" button after creating a key reloads the Integrations page, so the new row shows.
- Dev check: the key was created with `ApiKey.generate` from a runner (the same call the UI makes) and the system
  spec covers the UI path. `curl /api/v1/monitors` listed the 4 seeded monitors; `/api/v1/account` answered; no key gave 401.
