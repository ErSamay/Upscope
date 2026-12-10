# 017: Alert channels: Slack, Discord, Telegram, Microsoft Teams, Google Chat

| | |
|---|---|
| **Status** | In progress (waiting for a real webhook URL, D23) |
| **Phase** | 3 |
| **Depends on** | 016 |
| **Domain** | Alerting |

## Goal

Users connect chat tools on an "Integrations & API" page and pick them per monitor, next to email.
Each channel can send a test message, choose its events (down, up, expiry), and is turned off
automatically when the provider says the webhook no longer exists. Channels share one message format,
so adding a provider later is one class and one form partial.

## Provider facts (checked 2026-12-07)

| Provider | How we send | URL rule (https only) | Success | Gone for good |
|---|---|---|---|---|
| Slack | Incoming webhook, JSON `{ text, blocks }` | Host `hooks.slack.com`, path starts `/services/` | 200 body `ok` | 404 or 410 (`no_service`, `channel_not_found`) |
| Discord | Webhook, JSON `{ content, embeds: [...] }` | Host `discord.com`, `discordapp.com`, `ptb.discord.com` or `canary.discord.com`, path starts `/api/webhooks/` | 204 | 404 (`Unknown Webhook`) |
| Microsoft Teams | **Workflows** webhook ("Post to a channel when a webhook request is received"), JSON with one Adaptive Card attachment. Office 365 Connectors were retired in May 2026, so connector URLs are rejected | Host ends with `.logic.azure.com` or `.powerplatform.com` | 200 or 202 | 404 |
| Google Chat | Space incoming webhook, JSON `{ text }` | Host `chat.googleapis.com`, path starts `/v1/spaces/` | 200 | 404 |
| Telegram | Our bot: `POST https://api.telegram.org/bot<TOKEN>/sendMessage` with `chat_id`, `text`, `parse_mode: "HTML"` | Not a user URL. The chat is linked through the bot (below) | 200 `ok: true` | 403 (bot blocked or removed from the group) |

All providers: 429 means rate limited. Respect `Retry-After` (Discord also sends `retry_after` in the body) by
re-raising `Alerting::DeliveryError` with a `retry_in` value the job uses as the wait.

## Out of scope

- Webhooks to any URL. Spec 018.
- Delay and repeat. Spec 019.
- PagerDuty, Opsgenie, Zapier, Mattermost, SMS. Not in v1. The registry makes them one class each later.
- Interactive buttons (acknowledge from Slack). Not in v1.
- The "API" half of the page. Spec 030 adds the API keys card.

## User flow

### Add a webhook channel (Slack, Discord, Teams, Google Chat)

1. Sidebar "Integrations & API". The page shows one card per channel type, each with an "Add" button, then the list of existing channels.
2. "Add" on Slack opens `/integrations/new?kind=slack`: Name, Webhook URL (with a "How to get this URL" link to the provider's docs), event toggles (Down, Up, SSL and domain expiry), "Add to all current monitors" toggle (on).
3. Saves. Lands on the list with "Slack channel added." The new channel has a "Send test" button.
4. "Send test" posts "This is a test alert from Upscope." Flash: "Test message sent." or the provider's error.

### Add Telegram

1. "Add" on Telegram creates a channel named "Telegram" in state "Waiting for Telegram" and opens its page.
2. The page shows two buttons: "Open in Telegram (private chat)" to `https://t.me/<bot>?start=<code>` and "Add to a group" to `https://t.me/<bot>?startgroup=<code>`.
3. The user presses Start in Telegram. Our bot receives `/start <code>`, links the chat and replies "Connected to Upscope. Alerts for your monitors will arrive here."
4. The Upscope page updates without reload to "Connected to {chat title}".
5. Links expire after 1 hour. "Get a new link" makes a new code.

### Use on monitors

The monitor form "Notify" card (spec 007) lists every channel of the account with its type icon and name.
Disabled channels show a "Disabled" badge and cannot be checked.

### Disabled channels

When a provider answers "gone for good", the channel gets `disabled_at` and a reason. The Integrations page shows it with a warning:
"Disabled on {date}: {reason}. Fix the URL and save, or send a test, to turn it back on."

## Pages and UI

### Routes

```ruby
resources :alert_channels, path: "integrations", except: :show do
  resource :test, only: :create, module: :alert_channels
  resource :telegram_link, only: :create, module: :alert_channels
end
```

In `config/routes/webhooks.rb`:

```ruby
post "/webhooks/telegram", to: "webhooks/telegram#create", as: :telegram_webhook
```

| Method | Path | Controller#action | Result |
|---|---|---|---|
| GET | `/integrations` | `Dashboard::AlertChannelsController#index` | Type cards and channel list |
| GET | `/integrations/new?kind=` | `#new` | Form for a type. Telegram goes straight to `create` |
| POST | `/integrations` | `#create` | |
| GET | `/integrations/:id/edit` | `#edit` | Telegram: shows link status and buttons |
| PATCH | `/integrations/:id` | `#update` | |
| DELETE | `/integrations/:id` | `#destroy` | Email channels cannot be deleted (policy) |
| POST | `/integrations/:alert_channel_id/test` | `Dashboard::AlertChannels::TestsController#create` | Enqueue a test |
| POST | `/integrations/:alert_channel_id/telegram_link` | `Dashboard::AlertChannels::TelegramLinksController#create` | New link code |
| POST | `/webhooks/telegram` | `Webhooks::TelegramController#create` | Bot updates from Telegram |

Navigation: `Item.new(key: :integrations, label_key: "dashboard.nav.integrations", icon: "puzzle-piece", path_helper: :alert_channels_path)`, last in the list.
Copy icons `puzzle-piece`, and provider logos as small monochrome SVGs in `app/assets/images/providers/` (`slack.svg`, `discord.svg`, `teams.svg`, `google-chat.svg`, `telegram.svg`), drawn as simple marks from each brand's public press kit. Record the source of each in `app/assets/images/providers/SOURCES.md`.

### Index page

- Section "Alert channels": cards for Email (text: "Every team member gets email alerts. Invite people to add more."), Slack, Discord, Microsoft Teams, Google Chat, Telegram, Webhook (spec 018 shows "Coming soon" until then: **do not** render the Webhook card in this spec).
- Section "Your channels": `Ui::TableComponent` with type icon, name, events ("Down, Up, Expiry"), monitors count, state badge (Active, Disabled, Waiting for Telegram), and a row menu: Send test, Edit, Delete.
- Email channels are listed with name "Email: {address}" and only "Send test" and "Edit" (events).

### Form

Common fields: Name (required, max 100), events toggles (`notify_down`, `notify_up`, `notify_expiry`), and on create only "Add to all current monitors".
Per type partial in `app/views/dashboard/alert_channels/types/_<kind>.html.erb`:

| Kind | Fields |
|---|---|
| `email` | None (address comes from the member) |
| `slack`, `discord`, `teams`, `google_chat` | Webhook URL (`secret.webhook_url`), `url_field`. On edit shows the URL masked (`https://hooks.slack.com/services/T0…/…XYZ`) with a "Change URL" button that reveals an empty field. Blank keeps the old URL |
| `telegram` | None. Edit page shows link state |

### Copy

`config/locales/en/alerting.en.yml`: type names and one-line descriptions, help links, states, errors
("must be a Slack incoming webhook URL (https://hooks.slack.com/services/...)", and so on per provider),
test message text, disabled reasons ("Slack says this webhook no longer exists (404)"), Telegram texts.

## Data

### Migrations

1. `AddProviderColumnsToAlertChannels`:

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `secret_config` | text | yes | | Encrypted JSON (spec 016 pattern). Webhook URL lives here |
| `disabled_at` | timestamptz | yes | | |
| `disabled_reason` | string | yes | | Max 255 |
| `link_code` | string | yes | | Telegram only. Unique partial index where not null (concurrently) |
| `link_code_expires_at` | timestamptz | yes | | |

2. `AddIndexOnAlertChannelsLinkCode` (concurrently, unique, partial).

`config` (non-secret jsonb) holds `chat_id` and `chat_title` for Telegram.

### Channel type registry

`app/models/alerting/channel_types.rb`, same pattern as `Monitoring::CheckTypes` (spec 011):

```ruby
Type = Data.define(:key, :label_key, :icon, :sender_class, :secrets_class, :url_rule)
```

| key | sender_class | secrets_class | url_rule |
|---|---|---|---|
| `email` | `Alerting::Channels::EmailChannel` | `nil` | `nil` |
| `slack` | `Alerting::Channels::SlackChannel` | `AlertChannel::Secrets::Webhook` | `Alerting::UrlRules::Slack` |
| `discord` | `Alerting::Channels::DiscordChannel` | same | `Alerting::UrlRules::Discord` |
| `teams` | `Alerting::Channels::TeamsChannel` | same | `Alerting::UrlRules::Teams` |
| `google_chat` | `Alerting::Channels::GoogleChatChannel` | same | `Alerting::UrlRules::GoogleChat` |
| `telegram` | `Alerting::Channels::TelegramChannel` | `nil` | `nil` |

`AlertChannel` `kind` enum and `Alerting::Channels.for` read from it. Each `url_rule` is a small class with `valid?(uri)` and an error key.

### Model changes

- `AlertChannel`: `encrypts :secret_config`, `secret_hash`, `typed_secrets` like `Check` (spec 016). `active?` (`disabled_at` nil and, for Telegram, `chat_id` present). Scope `active`.
- `AlertChannel#wants?(event)` returns `false` when not `active?`.
- Validation: webhook kinds need a URL passing the kind's `url_rule`. Changing the URL clears `disabled_at`.

## Backend

### Message format

`Alerting::Message` (`app/models/alerting/message.rb`):
`Data.define(:event, :title, :text, :severity, :url, :fields)` where `severity` is `:down`, `:up`, `:warning` or `:info`, `fields` an array of `[label, value]`.

`Alerting::MessageBuilder` (`app/services/alerting/message_builder.rb`) builds it from a delivery (incident or expiry source) or for a test.
Example down message: title "Down: example.com", text "Timeout after 30 s", fields Monitor, URL, Started, url = incident URL.
Times in the account timezone (one channel serves many people).

Each sender turns a `Message` into its payload:

| Sender | Payload |
|---|---|
| `SlackChannel` | `text` = title (fallback), `blocks`: header, section with text, context with fields, button "View incident" |
| `DiscordChannel` | `embeds: [{ title, description: text, url, color, fields: [{ name, value, inline: true }], timestamp }]`. Colors: down `0xEF4444`, up `0x22C55E`, warning `0xF59E0B`, info `0x5B5BF0` |
| `TeamsChannel` | `{ type: "message", attachments: [{ contentType: "application/vnd.microsoft.card.adaptive", content: { type: "AdaptiveCard", version: "1.4", body: [TextBlock title, TextBlock text, FactSet fields], actions: [Action.OpenUrl] } }] }` |
| `GoogleChatChannel` | `{ text: "*title*\ntext\nfields...\nurl" }` (plain text formatting) |
| `TelegramChannel` | HTML text: `<b>title</b>`, text, fields as lines, link. Escape `&`, `<`, `>` in every value |
| `EmailChannel` | Unchanged mailer, but takes the `Message` for subject and fields where possible |

### Sending

- `Alerting::Channels::WebhookSender` (shared by the four webhook kinds): POST JSON through `Monitoring::Http::Client` (spec 016 options) with
  `timeout: 10`, `follow_redirects: false`. The client's SSRF guard applies, which also protects against a provider URL that resolves privately.
- Map results: success codes per table, 429 to retryable with `retry_in`, 5xx and timeouts to retryable, "gone for good" codes to `Alerting::ChannelGone`, other 4xx to `Alerting::DeliveryError` (no retry after the first: set `attempts` to max).
- `Alerting::Deliver` (spec 007) on `ChannelGone`: mark delivery `failed`, disable the channel with the reason, write the timeline event, do not retry.
- `DeliverAlertJob` uses `retry_in` when given: `retry_job(wait: retry_in)` capped at 10 minutes.

### Test messages

`Dashboard::AlertChannels::TestsController#create` enqueues `Alerting::SendTestJob(channel_id, user_id)` on `alerts`.
The job builds a test `Message` and calls the sender directly (no delivery row). It stores the result in `Rails.cache` for 2 minutes and
broadcasts a flash with Turbo to the user's stream (`turbo_stream_from Current.user, :notifications` in the dashboard layout, added here).
A successful test clears `disabled_at`.

### Telegram linking

ENV (add to `.env.example`): `TELEGRAM_BOT_TOKEN`, `TELEGRAM_BOT_USERNAME`, `TELEGRAM_WEBHOOK_SECRET`.
If `TELEGRAM_BOT_TOKEN` is blank, the Telegram card shows "Not configured on this server" and cannot be added.

| Step | Detail |
|---|---|
| Create | `link_code = SecureRandom.alphanumeric(32)` (Telegram start payloads allow `A-Za-z0-9_-`, max 64), `link_code_expires_at = 1.hour.from_now` |
| Webhook endpoint | `Webhooks::TelegramController < ActionController::API`. Reject unless header `X-Telegram-Bot-Api-Secret-Token` equals `TELEGRAM_WEBHOOK_SECRET` (`ActiveSupport::SecurityUtils.secure_compare`). Always answer `200` quickly to valid requests |
| `/start <code>` or `/start@bot <code>` | `Alerting::LinkTelegramChat`: find channel by unexpired code, store `chat_id` and `chat_title` (or the user's first name), clear the code, reply in the chat, broadcast refresh to the channel page |
| Unknown or expired code | Reply "This link has expired. Get a new one in Upscope." |
| Bot removed from group | `my_chat_member` update with status `left` or `kicked`: disable channels with that `chat_id` |
| Set the webhook | Rake task `telegram:set_webhook` calls `setWebhook` with `url = https://APP_HOST/webhooks/telegram` and `secret_token`. The user runs it after deploy. In development, linking needs a public tunnel; the spec does not require it |

Rate limit the Telegram endpoint: 60 per minute by IP.

### "Add to all current monitors"

On create, when checked, `Alerting::AttachToAllChecks` inserts `check_alert_channels` rows for every check of the account with one `insert_all` (unique index makes it safe).

### Policies

`AlertChannelPolicy`: `index?`, `new?`, `create?`, `edit?`, `update?` for `owner` and `admin`. `destroy?` same, but never for `email`. `test?` for `owner`, `admin`, `member`.

## Edge cases

| Case | Expected behavior |
|---|---|
| Slack URL pasted with spaces | Stripped |
| Office 365 connector URL (`*.webhook.office.com`) for Teams | Invalid, with the message "Microsoft retired these URLs. Create a Workflows webhook instead." and a help link |
| Discord returns 429 with `retry_after: 2.5` | Retried in about 3 seconds |
| Slack returns 404 `no_service` | Channel disabled, reason shown, monitors keep the link but the channel is skipped |
| Fix URL on a disabled channel | Re-enabled |
| Telegram code used twice | Second time: "expired" reply |
| Telegram message with `<script>` in a monitor name | Escaped |
| Delete a channel used by 30 monitors | Links cascade away. Confirm modal says "Used by 30 monitors." |
| Message longer than a provider limit (Discord embed description 4096, Telegram 4096) | Truncate text with an ellipsis |

## Security

- Webhook URLs are secrets (they let anyone post): encrypted, masked in the UI, never logged.
- Host allow lists per provider, plus the SSRF guard in the HTTP client.
- Telegram endpoint verifies the secret header with a constant-time compare. Link codes are random, single use, expire in 1 hour.
- Outbound text is escaped for each format.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/alerting/channel_types_spec.rb` | Registry classes exist, enum matches |
| `spec/models/alerting/url_rules/*_spec.rb` | Valid and invalid URLs per provider, Teams connector URL message |
| `spec/models/alert_channel_spec.rb` | Extend: secrets encrypted, masking, `active?`, URL change re-enables |
| `spec/services/alerting/message_builder_spec.rb` | Down, up, expiry and test messages, timezone |
| `spec/services/alerting/channels/*_spec.rb` | Exact payload per provider (compare with JSON fixtures in `spec/fixtures/alerting/`), escaping, truncation, status mapping |
| `spec/services/alerting/channels/webhook_sender_spec.rb` | Success, 429 with `retry_in`, 5xx retry, gone, other 4xx |
| `spec/services/alerting/deliver_spec.rb` | Extend: gone disables channel and does not retry |
| `spec/services/alerting/link_telegram_chat_spec.rb` | Link, expired, group title, `/start@bot` form |
| `spec/requests/webhooks/telegram_spec.rb` | Secret header required, start flow, `my_chat_member` left disables |
| `spec/requests/dashboard/alert_channels_spec.rb` | CRUD per kind, policy (member cannot create), email not deletable, attach to all, other account 404 |
| `spec/requests/dashboard/alert_channels/tests_spec.rb` | Enqueues job |
| `spec/jobs/alerting/send_test_job_spec.rb` | Sends, re-enables on success, stores error |
| `spec/system/alert_channels_spec.rb` | Add a Slack channel (WebMock), send test, see it on the monitor form |

## Done when

- [x] Every task below is complete.
- [ ] A Slack or Discord channel added in development receives a real test message (the user provides a webhook URL; the agent does not create accounts).
- [x] Down and up alerts reach chat channels chosen on a monitor.
- [x] A 404 from a provider disables the channel and shows the reason.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.
- [x] `.env.example` has the three Telegram keys.

## Tasks

1. Migrations, registry, `AlertChannel` secrets and states. Specs.
2. `Message`, `MessageBuilder`, refactor `EmailChannel` to use it. Spec 007 tests green.
3. URL rules, `WebhookSender`, Slack, Discord, Teams, Google Chat senders with payload fixtures. Specs.
4. `Deliver` and job changes for `ChannelGone` and `retry_in`. Specs.
5. Integrations page, forms, policy, navigation, logos. Request specs.
6. Tests controller, `SendTestJob`, user notification stream. Specs.
7. Telegram: sender, linking service, webhook controller, link controller, rake task. Specs.
8. Monitor form shows all channels with icons and disabled state. System spec.

## Open questions

None.

## Implementation notes

- **Registry:** `Alerting::ChannelTypes` drives the `AlertChannel` kind enum and `Alerting::Channels.for`. The type has a
  `webhook_url?` helper. Senders share `Alerting::Channels::ChatChannel` (payload, success and gone rules per provider)
  and `WebhookSender` (HTTP and status mapping). Telegram uses the same sender with the Bot API URL.
- **Errors:** `Alerting::DeliveryError` gained `retry_in` and `permanent?`. `DeliverAlertJob` now retries by hand
  (`retry_job`) instead of `retry_on`, because the wait depends on the error. Waits without `retry_in` match the old
  `polynomially_longer` curve without jitter (3 s, 18 s, 83 s, 258 s). 5 attempts, as before. The URL is never put in an
  error message (it is a secret, and the Telegram one holds the bot token).
- **Timeline copy:** "Email alert sent to ..." became "%{kind} alert sent to ...", with `channel_kind` stored in the event
  data. Old events have no kind and still read "Email".
- **Email:** the mailer is unchanged for down, up and expiry (the spec allows it). `AlertMailer#test_alert` was added for
  "Send test" on email channels. Expiry wording moved to `Alerting::ExpiryWording`, shared with the chat messages.
- **Telegram replies** go back in the webhook response body (`{ method: "sendMessage", ... }`), so linking needs no
  outbound request. Rate limit is 60 per minute by IP.
- **Google Chat** text is sent as is (the spec lists escaping for Telegram only). Slack text is escaped for mrkdwn.
  Discord mentions are turned off (`allowed_mentions: { parse: [] }`), so a monitor name cannot ping `@everyone`.
- **Monitor form:** inactive channels are shown with a badge and cannot be ticked. A monitor already linked to one keeps
  the link through a hidden field, so saving the form does not drop it. Channels load only when the form renders
  (Bullet flagged an unused preload before redirects).
- **Logos** are simple placeholder marks drawn for Upscope (`app/assets/images/providers/SOURCES.md`), to be replaced
  with press kit artwork before launch (D22).
- **Manual check in development** (rolled back): test messages to made-up Slack and Discord webhook URLs got a real
  404 from each provider, and both were treated as "gone" with the reason text. The Integrations page, both add forms
  and the monitor form render. A real message to a real channel waits for a webhook URL from the user (D23).
- **Not checked live:** Telegram linking needs a public URL for the bot webhook (the spec does not require it). It is
  covered by request specs.
