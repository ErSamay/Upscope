# 011: Keyword check, and the check type framework

| | |
|---|---|
| **Status** | Done |
| **Phase** | 2 |
| **Depends on** | 010 |
| **Domain** | Monitoring |

## Goal

A user can add a "Keyword" monitor: Upscope loads a URL and checks that a word or phrase
is present (or absent) in the response. This is the first check type after HTTP, so this spec
also builds the framework every later type uses: the type picker, per-type settings classes,
per-type form fields and per-type checkers.

## Out of scope

- Ping, port, heartbeat. Specs 012, 013, 014.
- Custom method, headers, body, auth for keyword checks. Spec 016 adds them to both HTTP and keyword.
- Regular expressions. Not in v1 (risk of slow patterns).
- Searching beyond the first 1 MB of the body. The client cap from spec 005 stays.

## User flow

1. On `/monitors`, the user clicks "New monitor". A type picker shows cards: "HTTP(S)" and "Keyword".
   Each card has an icon, a name and one line of description.
2. The user picks "Keyword". The form opens with `kind=keyword`: URL, Keyword, "Alert when" (keyword exists / keyword does not exist), Case sensitive toggle, plus the common fields.
3. The user saves. The monitor runs like an HTTP monitor, and fails with "Keyword not found" (or "Keyword found") when the rule is broken.
4. The type of a monitor cannot be changed after creation. The edit form shows the type as read-only text.

## Pages and UI

### Routes

| Method | Path | Controller#action | Page or result |
|---|---|---|---|
| GET | `/monitors/new` | `Dashboard::ChecksController#new` | Without `kind`: type picker. With a valid `kind`: the form for it |

`POST /monitors` reads `check[kind]`. Unknown kind: 422 with the picker.

### Type picker

- `Checks::TypePickerComponent` renders one card per entry of `Monitoring::CheckTypes::ALL`, in its order.
- Each card is a link to `new_check_path(kind: key)`.
- Spec 004's hint "More types are coming." is removed.

### Type registry

`app/models/monitoring/check_types.rb`:

```ruby
module Monitoring
  module CheckTypes
    Type = Data.define(:key, :label_key, :description_key, :icon, :settings_class, :checker_class, :target_kind)

    ALL = [
      Type.new(key: "http", label_key: "checks.types.http.label", description_key: "checks.types.http.description",
               icon: "globe-alt", settings_class: "Check::Settings::Http", checker_class: "Monitoring::Checkers::HttpChecker", target_kind: :url),
      Type.new(key: "keyword", label_key: "checks.types.keyword.label", description_key: "checks.types.keyword.description",
               icon: "document-magnifying-glass", settings_class: "Check::Settings::Keyword",
               checker_class: "Monitoring::Checkers::KeywordChecker", target_kind: :url)
    ].freeze

    def self.find(key) = ALL.find { it.key == key.to_s }
    def self.find!(key) = find(key) || raise(KeyError, "unknown check type #{key}")
  end
end
```

- Class names are strings, resolved with `constantize` when used, so load order does not matter.
- `Monitoring::Checkers.for(kind)` (spec 005) now reads `CheckTypes.find!(kind).checker_class.constantize`.
- `Check` kind enum values come from the registry: `enum :kind, Monitoring::CheckTypes::ALL.to_h { [it.key.to_sym, it.key] }, validate: true`.
- `target_kind` is `:url` or `:host` (spec 012) or `:none` (spec 014). It decides which target field and validator apply.
- Every later type spec adds one `Type` line. Nothing else in shared code changes.

Copy icons `globe-alt`, `document-magnifying-glass`.

### Form

- `_form.html.erb` renders the common fields, then `render "dashboard/checks/settings/#{check.kind}", f:` inside the "Monitor" card.
  The partial name is safe: `kind` is validated against the registry before render.
- New partials: `settings/_http.html.erb` (empty for now), `settings/_keyword.html.erb`.
- A hidden field `check[kind]` on the new form. Edit form shows the type label only.

Keyword fields:

| Field | Input | Rules | Hint |
|---|---|---|---|
| Keyword (`settings.keyword`) | `text_field` | Required, 1 to 200 characters, stripped | "A word or phrase to look for in the page" |
| Alert when (`settings.keyword_mode`) | Radio: "Keyword is missing" (`present`), "Keyword is found" (`absent`) | Required | "Choose 'found' to watch for error text, like 'Service unavailable'." |
| Case sensitive (`settings.case_sensitive`) | `toggle` | Boolean, default off | |

The stored mode names say what the user **expects**: `present` means "must be present", `absent` means "must be absent".

### Copy

`config/locales/en/checks.en.yml`: type labels and descriptions, keyword field labels and hints,
error labels: `keyword_missing` "Keyword not found", `keyword_found` "Keyword found".

| Type | Label | Description |
|---|---|---|
| `http` | HTTP(S) | Check that a website or API answers. |
| `keyword` | Keyword | Check that a page contains, or does not contain, some text. |

## Data

No new columns. Settings live in `checks.settings` (jsonb, spec 004).

### Settings classes

`app/models/check/settings/base.rb`:

```ruby
class Check::Settings::Base
  include ActiveModel::Model
  include ActiveModel::Attributes

  def self.permitted = attribute_names.map(&:to_sym)
  def to_h = attributes.compact
end
```

| Class | File | Attributes | Validations |
|---|---|---|---|
| `Check::Settings::Http` | `app/models/check/settings/http.rb` | None yet. Spec 016 adds them | |
| `Check::Settings::Keyword` | `app/models/check/settings/keyword.rb` | `keyword` (string), `keyword_mode` (string, default `"present"`), `case_sensitive` (boolean, default `false`) | `keyword` present, max 200. `keyword_mode` in `%w[present absent]` |

`Check` additions (in a concern `app/models/check/typed_settings.rb`):

- `check_type` returns `Monitoring::CheckTypes.find!(kind)`.
- `typed_settings` returns `check_type.settings_class.constantize.new(settings)`, memoized and reset when `settings` or `kind` changes.
- `settings=` accepts a hash or `ActionController::Parameters`, keeps only `settings_class.permitted` keys, casts through the settings class, and stores `to_h` with string keys.
- `validate :settings_valid`: runs `typed_settings.valid?` and copies each error to `errors` as `settings.<attribute>`, so the form builder shows it next to the field.
- `target` validation by `target_kind`: `:url` uses `UrlValidator`. Later specs add `:host` and `:none`.

Form builder: fields for settings use `f.fields_for :settings, check.typed_settings` and the builder looks up errors on the parent as `settings.<attribute>`. Add this lookup to `UiFormBuilder` (spec 001) for nested `settings` fields only.

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Monitoring::CheckTypes` | `app/models/monitoring/check_types.rb` | Registry |
| `Check::TypedSettings` | `app/models/check/typed_settings.rb` | Concern above |
| `Monitoring::Checkers::KeywordChecker` | `app/services/monitoring/checkers/keyword_checker.rb` | HTTP request plus keyword rule |
| `Monitoring::KeywordMatcher` | `app/models/monitoring/keyword_matcher.rb` | Pure: `match?(body, keyword, case_sensitive:)` |
| `Checks::TypePickerComponent` | `app/components/checks/type_picker_component.rb` | Cards |

### `KeywordChecker#call`

1. Reuse the HTTP path: call `HttpChecker` logic through a shared private method or by composing `HttpChecker.new(check).fetch`
   (extract `fetch` in `HttpChecker` that returns the `Http::Response` or a failed `Outcome`). Do not copy code.
2. If the HTTP part failed (timeout, status 400+, and so on): return that failed outcome.
3. Decode the body: use the charset from `Content-Type` if present, else UTF-8, and `scrub` invalid bytes.
4. `found = KeywordMatcher.match?(body, keyword, case_sensitive:)`. Case-insensitive uses `casecmp?`-style matching via `downcase` on both (Unicode aware in Ruby).
5. Mode `present` and not found: fail with `keyword_missing`. Mode `absent` and found: fail with `keyword_found`. Else pass.
6. `details` adds `{ keyword_found: true/false }`.

Add `keyword_missing` and `keyword_found` to `Monitoring::ErrorCodes`.

### Controller changes

- `new`: no `kind` param, render the picker. Valid `kind`: `@check = Current.account.checks.new(kind:)` with defaults.
- Strong params: `params.expect(check: [:kind, :target, :name, :interval_seconds, :timeout_seconds, { alert_channel_ids: [] }, { settings: {} }])`.
  Then the model keeps only the permitted settings keys for the kind. `kind` is ignored on update (remove it from the params in `update`).
- `Monitoring::CreateCheck` is unchanged except passing `kind`.

## Edge cases

| Case | Expected behavior |
|---|---|
| `/monitors/new?kind=ftp` | Picker, no error |
| Keyword with leading and trailing spaces | Stripped |
| Keyword only beyond the first 1 MB | Counts as missing. The keyword field hint says: "Only the first 1 MB of the page is searched." |
| Page in ISO-8859-1 with `charset` header | Decoded correctly before matching |
| Binary response (image) | Scrubbed text, keyword normally not found |
| Status 500 with the keyword in the error page, mode `absent` | Fails as `unexpected_status`, not `keyword_found`: status is checked first |
| Edit tries to change `kind` | Ignored |
| Extra unknown keys in `settings` | Dropped before save |

## Security

- `kind` is validated against the registry before any `constantize` or partial render.
- Unknown settings keys are dropped. Settings are cast by typed attributes.
- The keyword is plain text, never a regex.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/monitoring/check_types_spec.rb` | Every type's classes exist, `find!` raises for unknown, enum matches registry |
| `spec/models/check/settings/keyword_spec.rb` | Validations, defaults, `permitted` |
| `spec/models/check_spec.rb` | Extend: typed settings cast, unknown keys dropped, nested errors, kind immutable on update |
| `spec/models/monitoring/keyword_matcher_spec.rb` | Case sensitive and not, Unicode (`İstanbul`, `straße`), empty body |
| `spec/services/monitoring/checkers/keyword_checker_spec.rb` | Both modes, HTTP failure first, charset decode |
| `spec/components/checks/type_picker_component_spec.rb` | One card per type with links |
| `spec/form_builders/ui_form_builder_spec.rb` | Extend: nested settings errors shown |
| `spec/requests/dashboard/checks_spec.rb` | Extend: picker, keyword create, invalid keyword 422, unknown kind, kind not changeable |
| `spec/system/keyword_check_spec.rb` | Pick Keyword, create, see it in the list with type "Keyword" |

## Done when

- [x] Every task below is complete.
- [x] HTTP monitors behave exactly as before (all earlier tests pass unchanged, except the removed hint).
- [x] A keyword monitor goes down when its rule breaks, with the right cause label in the incident.
- [x] Adding a type needs only: a registry line, a settings class, a checker, a form partial, copy.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. `Monitoring::CheckTypes` for `http`. `Check::Settings::Base`, `Http`. `TypedSettings` concern. Switch the enum and `Checkers.for`. All old tests green.
2. Form builder nested errors. Form partial structure.
3. Type picker component and `new` changes.
4. `Keyword` settings, `KeywordMatcher`, `KeywordChecker` (with `HttpChecker#fetch` extraction), registry line, error codes.
5. Keyword partial and copy. Request and system specs.

## Open questions

None.

## Implementation notes

- **Missing `check[kind]` on create means `http`**, so old forms and the API keep working. An unknown kind gives 422 and the picker.
- **Settings casting:** `Check::TypedSettings#settings=` casts with the current kind, and `before_validation` casts again with the
  final kind, because `kind` may be assigned after `settings`. A model spec covers both orders.
- **Kind is fixed:** the model adds `kind: cannot be changed` on update, and the controller also drops `kind` from update params.
- **Case-insensitive matching uses Unicode case folding** (`downcase(:fold)`), not plain `downcase`, so `STRASSE` finds `straße`.
- **`HttpChecker#fetch` and `#outcome_for`** are public. `KeywordChecker` composes them, so the status is checked before the keyword.
- **Form:** `UiFormBuilder#radio_group` is new (fieldset, legend, hint, error). Nested `settings` fields read errors from the
  parent as `settings.<attribute>`. The target field moved to `_target_field.html.erb`, keyed on `target_kind`.
  A new form has a "Change type" link back to the picker.
- **Type labels** come from the registry everywhere (list badge, detail badge, list filter). `checks.kinds` copy was removed.
- **Tests changed on purpose:** tests that opened `/monitors/new` now pass `kind=http` or click the HTTP(S) card, and two tests that
  used `ping` as an unknown kind use `ftp` (ping became real in spec 012).
- **Manual run in development** (real network, rolled-back transaction, through `Monitoring::RunCheck`): keyword present passed;
  missing and unwanted keywords went down with incidents "Keyword not found" and "Keyword found".
