# 015: SSL certificate and domain expiry

| | |
|---|---|
| **Status** | Done |
| **Phase** | 2 |
| **Depends on** | 014 |
| **Domain** | Monitoring, Alerting |

## Goal

Upscope warns before an SSL certificate or a domain name expires. Certificate details come for free from
every HTTPS check. Domain expiry comes from a daily RDAP lookup. Reminders go to the monitor's alert
channels 30, 14, 7, 3 and 1 days before expiry. This spec also lets the alert pipeline send alerts that
are not about an incident.

## Decisions

| Topic | Decision | Why |
|---|---|---|
| Domain data source | **RDAP** (JSON over HTTPS, the IETF replacement for WHOIS), using the IANA bootstrap file `https://data.iana.org/rdap/dns.json` | Structured JSON with an `expiration` event. No text parsing. Covers 594 TLDs today, including `.com`, `.in`, `.org`, `.dev` |
| TLDs without RDAP (for example `.io` today) | Show "Unknown: this domain's registry does not offer RDAP lookups" | Better than fragile WHOIS parsing. Revisit if users ask |
| `whois` gem | **Not used.** Spec 000 §4 already says RDAP | |
| Expired certificate | Already fails the check as `ssl_error` (spec 005). Reminders are the early warning | |

## Out of scope

- Certificate chain problems other than what OpenSSL verification reports. Spec 005 already fails on them.
- Registrar name and nameserver changes. Not in v1.
- Choosing custom reminder days. Not in v1. Fixed list.

## User flow

1. A user has an HTTPS monitor. After its next run, the detail page shows a card "SSL certificate":
   "Expires in 54 days (Jan 30, 2027)", issuer "Let's Encrypt", last checked time.
2. The same page shows "Domain": "example.com expires in 250 days (Aug 13, 2027)", or "Unknown".
3. 30 days before the certificate expires, the monitor's channels get "[SSL] Certificate for example.com expires in 30 days".
4. More reminders at 14, 7, 3 and 1 days. If the certificate is renewed, reminders stop and restart for the new date.
5. The user can turn reminders off per monitor in the form ("Expiry reminders" card).

## Pages and UI

### Form

Card "Expiry reminders" (only for kinds with a URL or host target):

| Field | Applies to | Default |
|---|---|---|
| `ssl_expiry_reminders` toggle "Remind me before the SSL certificate expires" | `target_kind: :url` with `https` | on |
| `domain_expiry_reminders` toggle "Remind me before the domain expires" | `:url` and `:host`, when the target is a name, not an IP | on |

Hide each toggle when it does not apply (plain `http://` URL, IP target).

### Detail page cards

`Checks::ExpiryCardComponent` (one component, two uses: `kind: :ssl` or `:domain`).

| State | Text | Color |
|---|---|---|
| Unknown, never checked | "Not checked yet" | muted |
| Unknown, no RDAP | "Unknown: this domain's registry does not offer RDAP lookups" | muted |
| Lookup error | "Could not check: {error}" and last success if any | warn |
| More than 30 days | "Expires in {n} days ({date})" | up |
| 7 to 30 days | same text | warn |
| Under 7 days | same text | down |
| Expired | "Expired {n} days ago ({date})" | down |

SSL card also shows issuer (organization or common name of the issuer) and the certificate host name.

### Channel setting

`alert_channels.notify_expiry` toggle, default on. Spec 017's channel form shows it ("SSL and domain expiry").
Until then it is on for every channel.

### Emails

`AlertMailer#expiry(delivery)`:

- SSL subject: `[SSL] Certificate for {host} expires in {n} days`. On the last day: `expires tomorrow`.
- Domain subject: `[Domain] {domain} expires in {n} days`.
- Body: monitor name, expiry date in the recipient's timezone, issuer or domain, and "What to do" one line
  ("Renew the certificate with your provider." or "Renew the domain with your registrar."), button "Open monitor".

## Data

### Migrations

1. `AddExpiryColumnsToChecks` (nullable columns, safe):

| Column | Type | Notes |
|---|---|---|
| `ssl_expires_at` | timestamptz | `not_after` of the leaf certificate |
| `ssl_issuer` | string | Max 255 |
| `ssl_subject` | string | Max 255 |
| `ssl_checked_at` | timestamptz | |
| `domain_name` | string | Registrable domain used for the lookup |
| `domain_expires_at` | timestamptz | |
| `domain_checked_at` | timestamptz | Last attempt |
| `domain_lookup_status` | string | `ok`, `unsupported_tld`, `not_found`, `error` |
| `domain_lookup_error` | string | Max 255 |
| `ssl_expiry_reminders` | boolean | `null: false, default: true` |
| `domain_expiry_reminders` | boolean | `null: false, default: true` |

   Adding a column with a non-null default is safe on PostgreSQL 11 and newer; `strong_migrations` allows it.

2. `CreateExpiryReminders`:

| Column | Type | Null | Notes |
|---|---|---|---|
| `id` | bigint | no | PK |
| `account_id` | bigint | no | FK, cascade |
| `check_id` | bigint | no | FK, cascade |
| `kind` | string | no | Enum `ssl`, `domain` |
| `expires_at` | timestamptz | no | The expiry this reminder is about |
| `days_before` | integer | no | 30, 14, 7, 3 or 1 |
| `dispatched` | boolean | no | `true` when alerts were sent for this row, `false` for thresholds skipped because a smaller one was due |
| `created_at` | timestamptz | no | |

   Unique index on (`check_id`, `kind`, `expires_at`, `days_before`).

3. `GeneralizeAlertDeliveries` on the existing `alert_deliveries` table:
   - `add_reference :alert_deliveries, :expiry_reminder, foreign_key: { on_delete: :cascade }, index: { algorithm: :concurrently }`
     with `disable_ddl_transaction!`. `strong_migrations` wants the foreign key added without validation first, then validated in a
     second migration. Follow its message exactly.
   - `change_column_null :alert_deliveries, :incident_id, true`.
   - Check constraint `alert_deliveries_one_source`: `(incident_id IS NULL) <> (expiry_reminder_id IS NULL)`, added with
     `validate: false`, then validated in the next migration (the `strong_migrations` pattern).
   - Unique index on (`expiry_reminder_id`, `alert_channel_id`) `WHERE expiry_reminder_id IS NOT NULL`, concurrently.
4. `AddNotifyExpiryToAlertChannels`: boolean, `null: false, default: true`.

### Model changes

- `ExpiryReminder`: `belongs_to :check`, `:account`. Enum `kind`.
- `AlertDelivery`: `belongs_to :incident, optional: true`, `belongs_to :expiry_reminder, optional: true`. Validation: exactly one. `event` enum adds `ssl_expiry`, `domain_expiry`. `source` returns whichever is present.
- `AlertChannel#wants?(event)`: `ssl_expiry` and `domain_expiry` read `notify_expiry`.

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Monitoring::Http::Client` | (spec 005) | Captures the leaf certificate of the **first** HTTPS hop (the monitored host) into `Response#certificate` |
| `Monitoring::Certificate` | `app/models/monitoring/certificate.rb` | `Data.define(:not_after, :issuer, :subject, :host)`, built from `OpenSSL::X509::Certificate` |
| `Monitoring::RecordCertificate` | `app/services/monitoring/record_certificate.rb` | Called inside `ApplyResult` when the outcome has a certificate. Updates the SSL columns only if they changed, plus `ssl_checked_at` |
| `Monitoring::Rdap::Bootstrap` | `app/services/monitoring/rdap/bootstrap.rb` | Downloads and caches the IANA file in `Rails.cache` for 24 hours. `base_url_for(tld)` |
| `Monitoring::Rdap::Client` | `app/services/monitoring/rdap/client.rb` | `expiration_for(domain)` returns a `Time`, or raises `NotFound`, `Unsupported`, `LookupError` |
| `Monitoring::DomainName` | `app/models/monitoring/domain_name.rb` | `registrable(host)` with `PublicSuffix.domain`, `nil` for IPs and invalid names |
| `Monitoring::RefreshDomainExpiryJob` | `app/jobs/monitoring/refresh_domain_expiry_job.rb` | Daily. One lookup per distinct domain |
| `Monitoring::SendExpiryRemindersJob` | `app/jobs/monitoring/send_expiry_reminders_job.rb` | Daily. Creates reminder rows and dispatches |
| `Monitoring::DueExpiryReminders` | `app/services/monitoring/due_expiry_reminders.rb` | Pure logic: given days left and sent thresholds, which thresholds to record and which one to dispatch |
| `Alerting::Dispatch` | (spec 007) | Generalized: `new(source:, event:)`, where `source` is an `Incident` or an `ExpiryReminder` |

### Certificate capture

- In `Http::Client`, inside `http.start`, after the request on the first hop: `cert = http.peer_cert` when `use_ssl?`.
- `Outcome#details` gets `certificate: { not_after:, issuer:, subject:, host: }` (ISO 8601 times) when present.
- `ApplyResult` calls `RecordCertificate` in its transaction. The result row keeps `details` as before.
- A failed TLS handshake has no certificate. The SSL columns keep their last known values.

### Domain refresh (`RefreshDomainExpiryJob`, daily at 4am UTC, `maintenance` queue)

1. Select checks with `domain_expiry_reminders = true`, kinds with a URL or host target, not paused.
2. Compute `Monitoring::DomainName.registrable(host)` per check, group by domain.
3. For each domain (skip if looked up in the last 20 hours): `Rdap::Client.expiration_for(domain)`, at most one request per second
   overall (sleep between requests), timeout 10 seconds, `Accept: application/rdap+json`.
4. Write `domain_name`, `domain_expires_at`, `domain_checked_at`, `domain_lookup_status`, `domain_lookup_error` on every check of that domain with one `update_all`.
5. `Unsupported` (TLD missing from bootstrap): status `unsupported_tld`. `NotFound` (404): `not_found`. Other errors: `error` with message, keep the old `domain_expires_at`.

RDAP requests go to registry servers from the IANA file, not to user input, so `TargetGuard` is not needed.
The URL is built as `base_url + "domain/" + domain`, with the domain validated by `PublicSuffix`.

### Reminders (`SendExpiryRemindersJob`, daily at 9am UTC, `maintenance` queue)

`DueExpiryReminders.call(days_left:, already:)` with `THRESHOLDS = [30, 14, 7, 3, 1]`:

- `crossed = THRESHOLDS.select { days_left <= it }`. Nothing crossed: nothing to do.
- `to_dispatch = crossed.min`, unless it is in `already`.
- `to_record = crossed - already`. Rows for thresholds other than `to_dispatch` are stored with `dispatched: false`, so a monitor added 10 days before expiry gets one "14 days" style reminder, not 30 and 14 at once.
- Expired (`days_left < 0`): nothing. The check itself is failing with `ssl_error`, and the incident alert covers it. For domains, an expired domain makes the check fail by DNS too.

`days_left` = whole days between now and `expires_at`, floored, in UTC.
A renewal changes `expires_at`, so `already` for the new date is empty and the cycle restarts.

For each reminder to dispatch: create the `ExpiryReminder` row, then `Alerting::Dispatch.new(source: reminder, event: :ssl_expiry or :domain_expiry).call`.

### Alert pipeline changes (spec 007)

- `Alerting::Dispatch#call`: channels from `source.check.alert_channels` that `wants?(event)`; delivery rows reference the source; same idempotency through the unique indexes.
- `Alerting::Deliver`: writes timeline events only when the source is an incident.
- `Alerting::Channels::EmailChannel` picks the mailer method by event (`down`, `up`, `expiry`).
- `Monitoring::Hooks` callers change to `Dispatch.new(source: incident, event: :down)`.

### Configuration

`config/recurring.yml`: `refresh_domain_expiry` (every day at 4am) and `send_expiry_reminders` (every day at 9am), `maintenance` queue, in development and production.

### Gems

| Gem | Group | Note |
|---|---|---|
| `public_suffix` | default | Latest. It may already be in `Gemfile.lock` through another gem; add it to the `Gemfile` anyway, since we call it directly |

## Edge cases

| Case | Expected behavior |
|---|---|
| `http://` URL | No SSL card, no SSL toggle |
| Target is an IP | No domain card, no domain toggle |
| `www.shop.example.co.uk` | Domain `example.co.uk` |
| Two monitors on the same domain | One RDAP request |
| `.io` domain | "Unknown" card, no reminders, no errors in logs beyond info level |
| RDAP server down | `error` status, last known date kept, retried next day |
| Certificate renewed from 10 to 90 days left | Old reminders stay for the old date. No new reminder until 30 days before the new date |
| Monitor added with 2 days left | One reminder ("3 days" threshold dispatches; 30, 14, 7 recorded as skipped) |
| Reminder job runs twice the same day | Unique index stops duplicates |
| Channel with `notify_expiry` off | No delivery for that channel |

## Security

- RDAP hosts come from the IANA bootstrap over HTTPS, not from users. Domain input is validated by `PublicSuffix`.
- No user input in SQL. Grouping and updates use bound values.
- Certificate fields are escaped in views and emails.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/monitoring/certificate_spec.rb` | Built from a test certificate created with OpenSSL in the spec |
| `spec/services/monitoring/http/client_spec.rb` | Extend: certificate captured on first hop only (stub `peer_cert`) |
| `spec/services/monitoring/record_certificate_spec.rb` | Updates only on change, always touches `ssl_checked_at` |
| `spec/models/monitoring/domain_name_spec.rb` | Subdomains, multi-part TLDs, IPs, junk |
| `spec/services/monitoring/rdap/bootstrap_spec.rb` | Picks the right base URL, caches, unsupported TLD |
| `spec/services/monitoring/rdap/client_spec.rb` | Parses `expiration` (fixture from a real `.com` reply), 404, missing event, timeout |
| `spec/services/monitoring/due_expiry_reminders_spec.rb` | Every threshold case in the edge table |
| `spec/jobs/monitoring/refresh_domain_expiry_job_spec.rb` | One request per domain, statuses, 20 hour skip |
| `spec/jobs/monitoring/send_expiry_reminders_job_spec.rb` | Rows, dispatch once, idempotent |
| `spec/models/alert_delivery_spec.rb` | Extend: exactly one source |
| `spec/services/alerting/dispatch_spec.rb` | Extend: reminder source, `notify_expiry` |
| `spec/mailers/alert_mailer_spec.rb` | Extend: expiry subjects including "tomorrow" |
| `spec/components/checks/expiry_card_component_spec.rb` | Every state row |
| `spec/requests/dashboard/checks_spec.rb` | Extend: toggles saved, hidden when not applicable |

All RDAP calls stubbed with WebMock and stored JSON fixtures in `spec/fixtures/rdap/`.

## Done when

- [x] Every task below is complete.
- [x] An HTTPS monitor shows its certificate expiry after one run in development.
- [x] Running the domain job in development fills the domain card for `example.com`.
- [x] A test with a certificate 10 days from expiry sends exactly one reminder email.
- [x] Incident alerts work exactly as before.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. Migrations 1 and 4. Model changes on `Check` and `AlertChannel`.
2. Migration 2 and 3 (in the `strong_migrations` safe steps), `ExpiryReminder`, `AlertDelivery` changes. Specs.
3. Generalize `Alerting::Dispatch`, `Deliver`, `EmailChannel`, `Hooks`. All spec 007 tests green.
4. `Certificate`, client capture, `RecordCertificate` in `ApplyResult`. Specs.
5. `DomainName`, `Rdap::Bootstrap`, `Rdap::Client`, `RefreshDomainExpiryJob`. Specs with fixtures.
6. `DueExpiryReminders`, `SendExpiryRemindersJob`, `AlertMailer#expiry`. Specs.
7. Form card, `ExpiryCardComponent`, detail page cards, copy. Specs.
8. `recurring.yml`.

## Open questions

None.

## Implementation notes

- **Migrations:** one `add_column` per column, because strong_migrations cannot inspect a `change_table` block and asked
  for `safety_assured`, which was not used. The delivery changes are five small migrations: reference and index
  (concurrently), foreign key without validation, validate it, nullable `incident_id` with the check constraint not
  validated, validate it, and the unique reminder index (concurrently).
- **`Alerting::Dispatch.new(source:, event:)`:** the 007 specs and the hooks spec were updated to the keyword form only.
  `AlertDelivery` checks "exactly one source" on the associations (so built records work in specs) and the database checks it too.
- **RDAP:** `Monitoring::Rdap::Fetcher` does the HTTPS GETs with `Net::HTTP` (the `Accept` header is needed and
  `Http::Client` takes headers only from spec 016). Up to 3 HTTPS redirects. Errors live in `app/services/monitoring/rdap.rb`.
- **Fixtures:** `spec/fixtures/rdap/example_com.json` is a real Verisign reply for example.com, saved on 2026-12-10.
  `dns.json` is the IANA file cut down to six TLDs. The full IANA file had 594 services and no `.io`, as the spec says.
- **Domain refresh:** checks added after a recent lookup copy that lookup's values instead of waiting a day.
  Private suffixes are ignored (`foo.github.io` looks up `github.io`).
- **Reminder text** counts the days left when the email is built: "today", "tomorrow" or "in N days".
- **Manual run in development:** after one run, example.com showed "Expires in 75 days (Feb 22, 2027)", issuer
  "SSL Corporation". The domain job made 3 lookups in 3.8 s and the domain card showed "Expires in 246 days (Aug 13, 2027)".
- **Incident alerts** are unchanged: all spec 007 tests pass.
