# 007: Email alerts on down and up

| | |
|---|---|
| **Status** | Done |
| **Phase** | 1 |
| **Depends on** | 006 |
| **Domain** | Alerting |

## Goal

When an incident opens, the people chosen on the monitor get a "down" email. When it resolves,
they get an "up" email. The alert pipeline (channel, delivery row, job, retries, timeline entry)
is built here in a general way, so spec 017 only adds new channel classes.

## Rule: who can get email alerts

Email alerts go only to **members of the account** with a confirmed email.
To alert another address, invite that person (as `notify_only` in spec 026).
This stops Upscope being used to send email to strangers, and is the same rule UptimeRobot uses
("Need to alert more e-mail addresses? Invite people").

## Out of scope

- Slack, Discord, Telegram, Teams, Google Chat. Spec 017.
- Webhooks. Spec 018.
- Delay ("alert after X minutes down") and repeat. Spec 019. The `sequence` column is ready for repeats.
- Alert storm grouping. Spec 020.
- SMS and voice. Not in v1.
- An "Integrations" page to manage channels. Spec 017. In this spec, email channels exist one per member and are chosen per monitor.

## User flow

1. User creates or edits a monitor. A new card "Notify" lists the account's email channels as checkboxes,
   for example "Email: samay@example.com". On create, the current user's own channel is checked by default.
2. Monitor goes down. An incident opens. Each chosen channel gets one "down" email.
3. The incident timeline shows "Email alert sent to samay@example.com" (or "failed", with the error).
4. Monitor recovers. Each chosen channel gets an "up" email with the downtime duration.

## Pages and UI

### Routes

No new routes.

### Monitor form

New card "Notify" in `app/views/dashboard/checks/_form.html.erb`, after "Check settings":

- One checkbox per `AlertChannel` of the account, ordered by name: label "Email: {address}". Hint under the card:
  "Alerts are sent when the monitor goes down and when it is back up."
- No channels at all (should not happen after the backfill): text "No alert contacts yet."
- Field: `check[alert_channel_ids][]`. Include the hidden empty value, so unchecking all works.

### Timeline additions (spec 006 component)

| Event kind | Icon | Text |
|---|---|---|
| `alert_sent` | `envelope` (muted) | Email alert sent to {address} ({event}) |
| `alert_failed` | `exclamation-triangle` (warn) | Email alert to {address} failed: {error} |

`{event}` is "down" or "up". Copy icon `envelope`.

### Emails

Mailer `AlertMailer` in `app/mailers/alert_mailer.rb`, HTML and text views in `app/views/alert_mailer/`.

| Email | Subject | Body |
|---|---|---|
| `down` | `[Down] {check name} is down` | Monitor name, target, cause label and message, started at (recipient's timezone, with zone abbreviation), button "View incident" to the incident URL |
| `up` | `[Up] {check name} is back up` | Monitor name, target, "It was down for {duration}", started and resolved times, button "View incident" |

- Sender: `MAILER_FROM` (spec 002).
- Header `X-Upscope-Incident: {incident id}` for mail filters.
- Times use the recipient user's `timezone` (`Time.use_zone`).
- Links use `default_url_options` from the environment config. Production host comes from `APP_HOST` env. Add `APP_HOST` to `.env.example` and set `config.action_mailer.default_url_options = { host: ENV.fetch("APP_HOST"), protocol: "https" }` in `production.rb`.

### Production SMTP

`production.rb` reads `SMTP_ADDRESS`, `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD` from ENV and sets
`delivery_method = :smtp` with `enable_starttls_auto: true`. Add the keys to `.env.example`.
The provider is chosen later. Development keeps letter_opener.

### Copy

`config/locales/en/alerting.en.yml`: channel labels, form card text, timeline texts, email subjects and body lines.

## Data

### Tables

`alert_channels`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | bigint | no | | PK |
| `account_id` | bigint | no | | FK, `on_delete: :cascade`, indexed |
| `kind` | string | no | | Enum: `email`. Spec 017 adds more |
| `name` | string | no | | Shown in lists. For email: the address at creation time |
| `membership_id` | bigint | yes | | FK, `on_delete: :cascade`. Required for `email` |
| `config` | jsonb | no | `{}` | Non-secret settings per kind. Empty for email |
| `notify_down` | boolean | no | `true` | |
| `notify_up` | boolean | no | `true` | |
| `created_at`, `updated_at` | timestamptz | no | | |

Indexes:

- Unique `index_alert_channels_one_email_per_membership` on (`membership_id`) `WHERE kind = 'email'`.

`check_alert_channels`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | bigint | no | | PK |
| `check_id` | bigint | no | | FK, `on_delete: :cascade` |
| `alert_channel_id` | bigint | no | | FK, `on_delete: :cascade`, indexed |
| `created_at` | timestamptz | no | | |

Unique index on (`check_id`, `alert_channel_id`).

`alert_deliveries`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | bigint | no | | PK |
| `account_id` | bigint | no | | FK, `on_delete: :cascade` |
| `incident_id` | bigint | no | | FK, `on_delete: :cascade` |
| `alert_channel_id` | bigint | no | | FK, `on_delete: :cascade` |
| `event` | string | no | | Enum: `down`, `up` |
| `sequence` | integer | no | `0` | `0` for the first alert. Spec 019 uses 1, 2, ... for repeats |
| `status` | string | no | `"pending"` | Enum: `pending`, `sent`, `failed`, `skipped` |
| `attempts` | integer | no | `0` | |
| `sent_at` | timestamptz | yes | | |
| `error_message` | string | yes | | Max 500 |
| `created_at`, `updated_at` | timestamptz | no | | |

Indexes:

- Unique `index_alert_deliveries_uniqueness` on (`incident_id`, `alert_channel_id`, `event`, `sequence`).
- (`account_id`, `created_at DESC`) for later logs.

### Migrations

1. `CreateAlertChannels`, 2. `CreateCheckAlertChannels`, 3. `CreateAlertDeliveries`. New tables only.

Also add `alert_sent` and `alert_failed` to the `IncidentEvent` kind enum. It is a string enum, so no migration is needed.

### Models

| Model | File | Notes |
|---|---|---|
| `AlertChannel` | `app/models/alert_channel.rb` | `belongs_to :account`, `belongs_to :membership, optional: true`, `has_many :check_alert_channels, dependent: :delete_all`, `has_many :checks, through: :check_alert_channels`. Enum `kind`. Validates `name`, and `membership` present when `email`. `wants?(event)` returns `notify_down` or `notify_up`. `email_address` returns `membership.user.email` |
| `CheckAlertChannel` | `app/models/check_alert_channel.rb` | Join model. Validates the channel belongs to the same account as the check |
| `AlertDelivery` | `app/models/alert_delivery.rb` | `belongs_to :incident`, `:alert_channel`, `:account`. Enums `event`, `status` |

`Check`: `has_many :check_alert_channels, dependent: :delete_all`, `has_many :alert_channels, through: :check_alert_channels`.
`Account`: `has_many :alert_channels`. `Membership`: `has_one :email_alert_channel, -> { email }, class_name: "AlertChannel"`.

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Alerting::EnsureEmailChannel` | `app/services/alerting/ensure_email_channel.rb` | Find or create the email channel of a membership |
| `Alerting::Dispatch` | `app/services/alerting/dispatch.rb` | Create delivery rows for an incident event and enqueue jobs |
| `Alerting::DeliverAlertJob` | `app/jobs/alerting/deliver_alert_job.rb` | Sends one delivery with retries |
| `Alerting::Deliver` | `app/services/alerting/deliver.rb` | Runs the channel class, updates the row, writes the timeline event |
| `Alerting::Channels` | `app/services/alerting/channels.rb` | `for(kind)` returns the channel class |
| `Alerting::Channels::EmailChannel` | `app/services/alerting/channels/email_channel.rb` | Sends `AlertMailer` now (inside the job) |
| `Alerting::Channels::Base` | `app/services/alerting/channels/base.rb` | Interface: `initialize(delivery)`, `deliver!` raises on failure, `skip_reason` returns a string when the delivery must be skipped |
| `AlertMailer` | `app/mailers/alert_mailer.rb` | `down(delivery)`, `up(delivery)` |
| `Alerting::SyncCheckChannels` | `app/services/alerting/sync_check_channels.rb` | Sets a check's channels from submitted ids, only ids of the same account |

### Creating email channels

- **New sign ups:** `Accounts::BuildOwnerAccount` (spec 002) also builds the owner's email channel:
  `account.alert_channels.build(kind: :email, name: user.email, membership: membership)`. Update its spec.
- **Existing members:** rake task `alerting:backfill_email_channels` in `lib/tasks/alerting.rake` calls
  `Alerting::EnsureEmailChannel` for every membership, `notify_only` included (they exist to receive alerts).
  The user runs it once. The agent may run it only on the local development database. Development seeds call the service too.
- **New monitor default:** `Monitoring::CreateCheck` (spec 004) takes `alert_channel_ids`. When the param is absent
  (API or old forms), it attaches the creating user's email channel.

### `Alerting::Dispatch#call`

Input: `incident`, `event` (`:down` or `:up`).

1. Channels: `incident.check.alert_channels` that `wants?(event)`.
2. For each, `AlertDelivery.insert_all` style or `create!` rescuing `RecordNotUnique`: one row per (`incident`, channel, `event`, `sequence: 0`).
   Running `Dispatch` twice must not create or send twice.
3. Enqueue `Alerting::DeliverAlertJob.perform_later(delivery.id)` for each **newly created** row.

Called from `Monitoring::Hooks` right after `OpenIncident` (`:down`) and `ResolveIncident` (`:up`) return an incident.
`ResolveIncident` with `resolution: :paused` does **not** dispatch an `up` alert.

### `Alerting::DeliverAlertJob`

- `queue_as :alerts`.
- `retry_on Alerting::DeliveryError, wait: :polynomially_longer, attempts: 5`, with a block that runs after the last attempt:
  marks the row `failed` and writes the `alert_failed` event.
- `discard_on ActiveRecord::RecordNotFound`.
- `perform(delivery_id)` calls `Alerting::Deliver.new(delivery).call`.

### `Alerting::Deliver#call`

1. Lock the delivery row. If not `pending`, return (already done).
2. `channel = Alerting::Channels.for(delivery.alert_channel.kind).new(delivery)`.
3. If `channel.skip_reason`: status `skipped`, `error_message = skip_reason`. No event. Return.
   Email skip reasons: user not confirmed ("Email not confirmed"), membership gone.
4. Increment `attempts`. Call `channel.deliver!`. Mail errors reach the job because `raise_delivery_errors` is `true` in production (Rails default). Tests set it explicitly.
5. Success: status `sent`, `sent_at = now`, write `alert_sent` event with `data: { channel_name:, event: }`.
6. Failure: the channel raises `Alerting::DeliveryError` (wrapping SMTP and network errors). Save `error_message`, re-raise so `retry_on` retries.

Map errors in `EmailChannel`: `Net::SMTPServerBusy`, `Net::SMTPSyntaxError`, `Net::SMTPFatalError`, `Net::SMTPAuthenticationError`,
`Net::OpenTimeout`, `Net::ReadTimeout`, `Errno::ECONNREFUSED`, `SocketError` to `Alerting::DeliveryError`.

### Controller changes

`Dashboard::ChecksController`: permit `alert_channel_ids: []`. On create and update, pass them to
`Alerting::SyncCheckChannels.new(check, ids).call` inside the same transaction as the save.
Unknown or foreign ids are ignored silently.

## Edge cases

| Case | Expected behavior |
|---|---|
| Monitor with no channels | Incident opens, no deliveries, no events |
| Same incident dispatched twice | One delivery per channel and event |
| SMTP down for 10 minutes | Retries with backoff. After 5 attempts: `failed` and a timeline event |
| User changed their email | Alerts go to the new address. The channel `name` is updated by `EnsureEmailChannel` on next call; the UI shows `email_address`, not `name` |
| Member removed from the account | Channel row cascades away with the membership |
| Paused while down | Incident resolves with `paused`. No "up" email |
| Up email for an incident whose down email failed | Still sent. Each event is independent |
| Foreign channel id in form params | Ignored |

## Security

- Emails only to confirmed members of the account. No free-form addresses.
- `alert_channel_ids` filtered to the current account.
- Email content escapes user text (monitor name, error message).

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/alert_channel_spec.rb` | Validations, `wants?`, `email_address`, one email channel per membership |
| `spec/models/check_alert_channel_spec.rb` | Same-account rule, uniqueness |
| `spec/models/alert_delivery_spec.rb` | Enums, uniqueness index |
| `spec/services/alerting/ensure_email_channel_spec.rb` | Creates once, updates name |
| `spec/services/alerting/dispatch_spec.rb` | Rows and jobs per wanted channel. Idempotent. Respects `notify_up` and `notify_down` |
| `spec/services/alerting/deliver_spec.rb` | Sent, skipped (unconfirmed), failure re-raises, non-pending is a no-op, timeline event |
| `spec/jobs/alerting/deliver_alert_job_spec.rb` | Queue, retries, failed after last attempt |
| `spec/services/alerting/sync_check_channels_spec.rb` | Sets, clears, ignores foreign ids |
| `spec/services/monitoring/hooks_spec.rb` | Extend: dispatch on open and on recovered resolve, not on paused resolve |
| `spec/services/accounts/build_owner_account_spec.rb` | Extend: builds the email channel |
| `spec/mailers/alert_mailer_spec.rb` | Subjects, recipient, timezone, incident link, header, escaped name |
| `spec/requests/dashboard/checks_spec.rb` | Extend: channel ids saved on create and update, foreign ids ignored |
| `spec/tasks/alerting_rake_spec.rb` | Backfill creates missing channels only |
| `spec/system/email_alerts_spec.rb` | Monitor with default channel goes down: one down email delivered, timeline shows "sent". Recovers: one up email |

## Done when

- [x] Every task below is complete.
- [x] In development, a monitor going down and up produces one down and one up email in `/letter_opener`.
- [x] Incident timeline shows the alert events.
- [x] Monitor form shows and saves the Notify checkboxes.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.
- [x] `.env.example` has `APP_HOST` and the `SMTP_*` keys.

## Tasks

1. Migrations and models, with specs. Associations. Factories.
2. `EnsureEmailChannel`, `BuildOwnerAccount` change, rake backfill, seeds. Specs.
3. `Channels::Base`, `EmailChannel`, `AlertMailer` and views. Specs.
4. `Dispatch`, `Deliver`, `DeliverAlertJob`. Specs.
5. Wire `Monitoring::Hooks`. Spec.
6. Form card, `SyncCheckChannels`, controller params, `CreateCheck` default. Specs.
7. Timeline event kinds and icon.
8. Production mailer settings and `.env.example`.
9. System spec.

## Open questions

None.

## Implementation notes

- **Owner channel on sign up:** `BuildOwnerAccount` builds the channel through the membership
  (`membership.build_email_alert_channel(account:, ...)`). Built through `account.alert_channels`, autosave saved the
  membership before its account and failed on `memberships.account_id`.
- **Enums:** `AlertDelivery` uses `prefix: true` for `event` (`event_down?`), so `AlertDelivery.down` does not read like a
  check status.
- **`Dispatch`** uses `insert_all(..., unique_by: :index_alert_deliveries_uniqueness, returning: :id)`, so a repeat inserts
  nothing and returns no ids, and only new rows get a job. Jobs are enqueued with `ActiveRecord.after_all_transactions_commit`.
- **`Deliver`:** the row lock covers the pending check, the skip and the attempt count. The email is sent after that
  transaction, so a slow SMTP server does not hold a database lock. Only one job exists per row, so this is enough here.
- **Recipient label:** `Channels::Base#recipient_label` gives the timeline text (the email address for email). Spec 017 can
  override it per kind. `alert_failed` events also store `error`.
- **Live timeline:** `Deliver` and `mark_failed` call `Incidents::BroadcastIncident`, so the timeline updates without reload.
- **Monitor form:** channel ids are read with `params.dig(:check, :alert_channel_ids)`, never assigned through
  `alert_channel_ids=` (which would load channels of other accounts). Absent field: create attaches the user's own channel,
  update leaves channels alone. The update saves the check and the channels in one transaction.
- **`CreateCheck`** takes `user:` and `alert_channel_ids:`. Dev seeds pass `user:`.
- **Production `APP_HOST`:** required at runtime (`KeyError` "APP_HOST is not set"). The Docker build runs
  `assets:precompile` with `SECRET_KEY_BASE_DUMMY` and no `APP_HOST`, so only then a `localhost` placeholder is used.
  `raise_delivery_errors = true` is set in production and test.
- **Times in emails:** `time.formats.alert` (`%b %-d, %Y %H:%M %Z`), inside `Time.use_zone(user.timezone)`.
- **Backfill:** `bin/rails alerting:backfill_email_channels` prints how many channels it created. It was run on the local
  development database only (created 2, then 0 on the second run). The user runs it in other environments.
- **Manual run:** a local target went down and up. One down and one up email reached `/letter_opener`, each linking to
  the incident, and the timeline showed both "alert sent" events.
