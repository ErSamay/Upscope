# 016: Advanced HTTP settings

| | |
|---|---|
| **Status** | Done |
| **Phase** | 2 |
| **Depends on** | 015 |
| **Domain** | Monitoring |

## Goal

HTTP and keyword monitors can test real APIs: choose the method, send headers and a body, use basic auth,
decide which status codes mean "up", turn redirect following off, and treat slow responses as failures.
Secrets (headers, body, password) are encrypted in the database. This spec sets up Active Record encryption for the whole app.

## Decision: slow responses

A response slower than the threshold is a **failure** with cause "Slow response (2.4 s, limit 2 s)". It goes through the
normal verify, incident and alert path. UptimeRobot sends a separate "slow" alert without marking the monitor down;
one path is simpler and still gives the user the alert. If users ask for "slow but up", add a status later.

## Out of scope

- Bearer token helpers, OAuth, client certificates. Not in v1. A custom `Authorization` header covers bearer tokens.
- Checking response headers or JSON paths. Not in v1.
- Multi-step API checks. Not in v1.

## User flow

1. On an HTTP or keyword monitor form, the user opens the card "Advanced settings" (collapsed by default, a `<details>` element).
2. Sets method `POST`, adds header `Content-Type: application/json`, body `{"ping":true}`.
3. Sets "Up status codes" to `200-299, 401` (an endpoint that answers 401 without auth is fine).
4. Sets "Alert if slower than" to 2000 ms.
5. Saves. Values are stored; secret ones encrypted. On edit, the header values and body are shown again (the owner may see them); the password field is empty with the hint "Leave empty to keep the current password."

## Pages and UI

### Advanced settings card (HTTP and keyword)

| Field | Input | Rules | Default |
|---|---|---|---|
| Method (`settings.http_method`) | Select: GET, HEAD, POST, PUT, PATCH, DELETE, OPTIONS | In the list | GET |
| Request headers (`secret.headers`) | Repeating rows: name, value, remove button. "Add header" button. Stimulus `checks--header-rows` | Max 20. Name: RFC 7230 token characters, max 100. Value: max 2000, no CR or LF. Forbidden names (case insensitive): `Host`, `Content-Length`, `Transfer-Encoding`, `Connection`, `Upgrade`, `TE`, `Trailer`, `Proxy-*` | none |
| Request body (`secret.body`) | `text_area`, monospace | Max 10,000 bytes. Only for POST, PUT, PATCH, DELETE (hidden otherwise) | empty |
| Basic auth username (`secret.auth_username`) | `text_field` | Max 200 | empty |
| Basic auth password (`secret.auth_password`) | `password_field`, autocomplete off | Max 200. Blank on update keeps the old value | empty |
| Up status codes (`settings.up_status_codes`) | `text_field` | Comma separated codes or ranges, each in 100 to 599, max 20 parts. Example `200-299, 401` | `200-399` |
| Follow redirects (`settings.follow_redirects`) | `toggle` | Boolean | on |
| Alert if slower than (`settings.slow_threshold_ms`) | `number_field` with "ms" suffix | Empty, or 100 to 60,000, and below `timeout_seconds * 1000` | empty |

- The card shows a summary line when collapsed: "GET, 2 headers, codes 200-399, follow redirects".
- The `UrlValidator` "credentials" error message (spec 004) changes to: "must not contain a username or password. Use Basic auth in Advanced settings."

### Detail page

Header line adds the method when it is not GET (badge "POST").

## Data

### Active Record encryption setup

- Keys come from ENV, read in `config/application.rb`:

  ```ruby
  config.active_record.encryption.primary_key = ENV["AR_ENCRYPTION_PRIMARY_KEY"]
  config.active_record.encryption.deterministic_key = ENV["AR_ENCRYPTION_DETERMINISTIC_KEY"]
  config.active_record.encryption.key_derivation_salt = ENV["AR_ENCRYPTION_KEY_DERIVATION_SALT"]
  ```

- `config/environments/test.rb` sets fixed test-only values (generated once, safe to commit because they protect nothing).
- Add the three keys to `.env.example` with the comment "Generate with `bin/rails db:encryption:init`".
  The agent generates development values into `upscope-app/.env` (never printed in chat, guardrail on secrets), and tells the user.
- Boot check `config/initializers/encryption_keys.rb`: in production, raise if any key is missing.
- Add `docs/decisions/0003-active-record-encryption-keys-in-env.md` (short ADR: keys in ENV, not credentials, because deploys already use ENV; losing the keys makes encrypted data unreadable, so back them up with the database backups).

### Migration

`AddSecretSettingsToChecks`: `add_column :checks, :secret_settings, :text` (nullable, safe).

### Model

In `Check::TypedSettings` (spec 011):

- `encrypts :secret_settings`.
- `secret_hash` returns `JSON.parse(secret_settings || "{}")`. `secret_hash=(hash)` stores `hash.to_json`. JSON is handled by hand on a plain text column, so encryption wraps a string.
- `typed_secrets` returns `check_type.secrets_class&.constantize&.new(secret_hash)`.
- Registry: `Type` gets a `secrets_class:` field. `http` and `keyword` use `"Check::Secrets::Http"`. Others `nil`.
- `secret=` (form setter) merges: a blank `auth_password` keeps the stored one. Headers arrive as an array of `{ name:, value: }`; blank rows are dropped.
- Nested errors copied as `secret.<attribute>` like settings.

| Class | File | Attributes | Validations |
|---|---|---|---|
| `Check::Secrets::Http` | `app/models/check/secrets/http.rb` | `headers` (array of hashes), `body` (string), `auth_username`, `auth_password` | Header rules above. Body size. Password without username is invalid |
| `Check::Settings::Http` | (spec 011) | Adds `http_method`, `up_status_codes`, `follow_redirects`, `slow_threshold_ms` | Rules above |
| `Check::Settings::Keyword` | (spec 011) | Inherits from `Check::Settings::Http` | Its own plus the inherited ones |

### `Monitoring::StatusCodeList`

`app/models/monitoring/status_code_list.rb`. Pure: `parse("200-299, 401")` returns a list of ranges or raises
`ArgumentError` with a message the validator shows. `include?(code)`. `to_s` normalizes spacing.

## Backend

### `Monitoring::Http::Client` changes (spec 005)

New keyword arguments: `method:`, `headers:`, `body:`, `basic_auth:` (`[user, pass]` or `nil`), `follow_redirects:`.

- Build the request class from the method (`Net::HTTP::Post` and so on).
- Set user headers first, then our fixed ones only when absent (`User-Agent`, `Accept`). `Accept-Encoding: identity` is always ours.
- `basic_auth` with `request.basic_auth(user, pass)`.
- Body only for methods that allow one.
- `follow_redirects: false` returns the 3xx response as the final one.
- On redirect, as browsers do: 303 always becomes GET without body; 301 and 302 after POST become GET without body; 307 and 308 keep method and body.
- On a redirect to a **different host**, drop `Authorization` and basic auth (do not leak credentials to another host).
- `HEAD` reads no body.

### `HttpChecker` and `KeywordChecker` changes

1. Pass the new options from settings and secrets.
2. Up when `StatusCodeList.parse(settings.up_status_codes).include?(status)`. Else `unexpected_status`.
3. After a pass on status (and keyword, for keyword checks): if `slow_threshold_ms` is set and `elapsed_ms > slow_threshold_ms`, fail with `slow_response`
   and `error_message` "2.4 s, limit 2 s".
4. Keyword checks with method `HEAD` are invalid (no body). Validation error on the method field: "Keyword monitors need a method that returns a body."

Add `slow_response` ("Slow response") to `Monitoring::ErrorCodes`.

### Logging

Never log headers, body, username or password. `Http::Client` logs method, host, status and time only.
Add `secret_settings` to `config.filter_parameters` (`config/initializers/filter_parameter_logging.rb`), together with `headers`, `body`, `auth_password`.

## Edge cases

| Case | Expected behavior |
|---|---|
| Header `X-Test: a\r\nInjected: b` | Invalid |
| Header `Host: evil.com` | Invalid (forbidden name) |
| 21 headers | Invalid |
| Edit with empty password | Old password kept |
| User wants to remove the password | Clear username and password together. Username blank means no auth, password dropped |
| Redirect from `api.example.com` to `login.other.com` | Auth header not sent to the second host |
| `up_status_codes = "abc"` | Invalid with the parser's message |
| Slow threshold 40,000 with timeout 30 s | Invalid |
| POST that redirects with 302 | Follows as GET without body |
| Keyword check with HEAD | Invalid |
| Encryption keys missing in development | Saving a check with secrets raises a clear error. The agent added keys to `.env`, so this only happens on a fresh machine |

## Security

- Secrets encrypted at rest (AES-256-GCM, Active Record default). Keys outside the repo.
- Secrets never logged, filtered from params logs.
- Header injection and request smuggling headers blocked.
- Credentials not forwarded across hosts on redirect.
- Members can see header values on the edit form. Notify-only users cannot log in. Spec 026 may hide values from `member` if needed.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/monitoring/status_code_list_spec.rb` | Parse, ranges, errors, `include?` |
| `spec/models/check/secrets/http_spec.rb` | Every header rule, body size, password without user |
| `spec/models/check/settings/http_spec.rb` | Method list, codes, threshold vs timeout |
| `spec/models/check_spec.rb` | Extend: secrets round trip encrypted (raw column is not plain JSON), blank password keeps old, keyword plus HEAD invalid |
| `spec/services/monitoring/http/client_spec.rb` | Extend: each method, headers order, basic auth, body, redirect method rules, auth dropped on cross-host redirect, no-follow |
| `spec/services/monitoring/checkers/http_checker_spec.rb` | Extend: custom codes, slow response |
| `spec/requests/dashboard/checks_spec.rb` | Extend: save advanced settings, password kept on blank, filtered params in logs |
| `spec/system/advanced_http_spec.rb` | Add and remove header rows, body field shows only for POST |

## Done when

- [x] Every task below is complete.
- [x] An HTTP monitor can POST JSON with a custom header and basic auth, verified against a WebMock stub in tests and a real endpoint (for example `https://httpbin.org/post`) in development.
- [x] `secret_settings` in the database is ciphertext.
- [x] ADR 0003 exists. `.env.example` has the three encryption keys.
- [x] All earlier HTTP and keyword tests still pass.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. Encryption config, test keys, `.env` keys, boot check, ADR 0003, parameter filtering.
2. Migration, `Check::Secrets::Http`, `typed_secrets`, setters. Specs.
3. `StatusCodeList`, settings additions. Specs.
4. `Http::Client` options and redirect rules. Specs.
5. Checker changes, slow response, error code. Specs.
6. Advanced card, header rows controller, summary line, detail badge. Request and system specs.

## Open questions

None.

## Implementation notes

- **Keys:** development keys were generated with `bin/rails db:encryption:init` straight into `upscope-app/.env`
  (values never printed; a backup of the old `.env` was kept outside the repo). Test keys are fixed in
  `config/environments/test.rb`. The production boot check skips the Docker build step (`SECRET_KEY_BASE_DUMMY`).
- **Defaults are not stored:** `Check::Settings::Http#to_h` drops values equal to the defaults, so existing and plain
  checks keep `settings = {}`.
- **Up status codes** are saved normalized (`200 -299,401` becomes `200-299, 401`). A value that does not parse is kept
  as typed so the form shows it with the parser's message.
- **Default headers:** Net::HTTP adds its own `User-Agent` and `Accept`, so "only when absent" means "not set by the user".
  `Accept-Encoding: identity` always wins.
- **Removing every header row:** the form always sends one blank row (dropped by the model), so an empty list clears
  the stored headers instead of keeping them.
- **Params:** `secret` is permitted with an explicit list (`body`, `auth_username`, `auth_password`, `headers: [[name, value]]`).
  It is filtered from logs as `[FILTERED]` (the existing `:secret` filter, plus `secret_settings`, `headers`, `body`, `auth_password`).
- **Card:** a native `<details>` element, opened on the server when one of its fields has an error. The stored password
  is never rendered; a hint says a blank one keeps it.
- **Manual run in development** (rolled back afterwards): a POST to `https://httpbin.org/post` with a JSON body, a custom
  header and basic auth passed (200); httpbin echoed the body, the header, `Authorization: Basic` and
  `User-Agent: UpscopeBot/1.0`. `https://httpbin.org/basic-auth/ops/...` returned 200. The `secret_settings` column held
  ciphertext (`{"p":...`), not the secrets.
