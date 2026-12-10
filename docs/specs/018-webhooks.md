# 018: Webhooks

| | |
|---|---|
| **Status** | Done |
| **Phase** | 3 |
| **Depends on** | 017 |
| **Domain** | Alerting |

## Goal

A user can send alerts to any HTTPS endpoint as signed JSON, to connect Upscope with their own systems,
Zapier-like tools or on-call software. The payload has a fixed, versioned schema that is documented,
and every request is signed so the receiver can trust it.

## Out of scope

- Custom payload templates with placeholders. Not in v1. The fixed schema is easier to support.
- Form-encoded payloads. Not in v1.
- A delivery log page per webhook. Not in v1. Failures show in incident timelines and on the channel row.

## User flow

1. On Integrations, the Webhook card has "Add". Form: Name, URL, extra headers (optional), event toggles.
2. After saving, the edit page shows the **signing secret** (masked, "Reveal" and "Copy" buttons) and "Rotate secret".
3. "Send test" posts a `test` event. The flash shows the HTTP status the endpoint answered.
4. Alerts post `monitor.down`, `monitor.up`, `ssl.expiring` and `domain.expiring` events.

## Pages and UI

### Routes

Reuses spec 017 routes. Adds:

| Method | Path | Controller#action | Result |
|---|---|---|---|
| POST | `/integrations/:alert_channel_id/signing_secret` | `Dashboard::AlertChannels::SigningSecretsController#create` | Rotate the secret |

### Form (`types/_webhook.html.erb`)

| Field | Rules |
|---|---|
| URL (`secret.webhook_url`) | `https` only in production (`http` allowed when `ALLOW_PRIVATE_TARGETS=true`, for local testing). Max 2048. No credentials in the URL. Not a private address (`UrlValidator` from spec 004). Masked on edit like spec 017 |
| Headers (`secret.headers`) | Same rows and rules as spec 016 (reuse the header validation in a shared `HeaderListValidator`). Max 10. `Content-Type`, `User-Agent` and `X-Upscope-*` are reserved |

Edit page adds the "Signing secret" card. The Integrations index now renders the Webhook card that spec 017 left out.

Help text on the form, collapsible, shows an example payload and how to verify the signature (copy below).

Channel type registry line: `key: "webhook"`, sender `Alerting::Channels::WebhookChannel`, secrets `AlertChannel::Secrets::CustomWebhook`, icon `code-bracket`. Copy icon `code-bracket`.

## Payload (version 1)

Every request: `POST`, `Content-Type: application/json`, `User-Agent: Upscope-Webhooks/1`, body UTF-8 JSON.

```json
{
  "id": "evt_01JF8Z7Q2M4N6P8R0T2V4X6Y8Z",
  "type": "monitor.down",
  "version": 1,
  "created_at": "2026-12-07T10:15:30Z",
  "account": { "id": 12, "name": "Samay's workspace" },
  "monitor": {
    "id": 345,
    "name": "example.com",
    "type": "http",
    "target": "https://example.com",
    "url": "https://APP_HOST/monitors/345"
  },
  "incident": {
    "id": 678,
    "started_at": "2026-12-07T10:14:50Z",
    "resolved_at": null,
    "duration_seconds": 40,
    "cause": { "code": "timeout", "label": "Timeout", "message": "No response in 30 s" },
    "url": "https://APP_HOST/incidents/678"
  }
}
```

| `type` | Sent when | Extra object |
|---|---|---|
| `monitor.down` | Incident opens | `incident` |
| `monitor.up` | Incident resolves | `incident` (with `resolved_at`) |
| `ssl.expiring` | Expiry reminder (spec 015) | `expiry: { kind: "ssl", expires_at, days_left, issuer }` |
| `domain.expiring` | Expiry reminder | `expiry: { kind: "domain", expires_at, days_left, domain }` |
| `test` | "Send test" | none (monitor is `null`) |

Rules:

- `id` is unique per event and stable across retries of that event: `"evt_" + delivery id` encoded as a fixed-width base32 string (or `"evt_test_" + random` for tests). Receivers use it to ignore duplicates.
- New fields may be added within version 1. Fields are never removed or renamed without a new `version`.
- Times are UTC ISO 8601.
- `Alerting::WebhookPayload` (`app/services/alerting/webhook_payload.rb`) builds it. One method per `type`.

## Signing

Headers on every request:

| Header | Value |
|---|---|
| `X-Upscope-Event` | The `type` |
| `X-Upscope-Delivery` | The `id` |
| `X-Upscope-Timestamp` | Unix seconds at send time |
| `X-Upscope-Signature` | `v1=` + hex of `HMAC-SHA256(secret, "#{timestamp}.#{raw_body}")` |

- Secret: `"whsec_" + SecureRandom.urlsafe_base64(32)`, stored in `secret_config` (encrypted), created with the channel.
- Rotate: replaces the secret at once. (No overlap period in v1; the UI warns "Requests signed with the old secret will fail verification at once.")
- The help text tells receivers to: recompute the HMAC over the raw body, compare in constant time, and reject timestamps older than 5 minutes.

Verification example in the help text (Ruby, and a short Node.js one):

```ruby
expected = "v1=" + OpenSSL::HMAC.hexdigest("SHA256", secret, "#{timestamp}.#{raw_body}")
Rack::Utils.secure_compare(expected, signature_header)
```

## Data

No new tables. Uses `alert_channels.secret_config` with `AlertChannel::Secrets::CustomWebhook`:

| Attribute | Rules |
|---|---|
| `webhook_url` | Above |
| `headers` | Above |
| `signing_secret` | Present. Generated, never user input |

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Alerting::Channels::WebhookChannel` | `app/services/alerting/channels/webhook_channel.rb` | Build payload, sign, POST, map status |
| `Alerting::WebhookPayload` | `app/services/alerting/webhook_payload.rb` | Payload per type |
| `Alerting::WebhookSignature` | `app/models/alerting/webhook_signature.rb` | Pure: `header(secret, timestamp, body)` and `valid?(...)` (used by our own tests) |
| `HeaderListValidator` | `app/validators/header_list_validator.rb` | Extracted from spec 016, used by both |

### Sending rules

- POST through `Monitoring::Http::Client`: `timeout: 10`, `follow_redirects: false`, user headers first, then ours (ours win).
- 2xx: success. 410: `ChannelGone` (receiver says stop). 429, 5xx, timeouts, connection errors: retry (spec 007 backoff, 5 attempts). Other 4xx: fail without retry.
- The body is serialized **once** and the same bytes are signed and sent.
- `WebhookChannel` ignores the `Alerting::Message` text fields and uses the payload builder; it still receives the delivery to know the source.

## Edge cases

| Case | Expected behavior |
|---|---|
| Endpoint answers 301 | Not followed. Counts as failure "Redirects are not followed. Use the final URL." |
| Endpoint takes 15 s | Timeout, retried |
| Endpoint returns 410 | Channel disabled with reason "Endpoint asked to stop (410)" |
| URL resolves to a private IP at send time | `blocked_target`, failure, no retry |
| User header `X-Upscope-Signature: fake` | Rejected by validation |
| Retry of the same delivery | Same `id`, new timestamp and signature |

## Security

- HMAC signature with timestamp, constant-time comparison advice, per-channel secret, rotation.
- SSRF guard on every send. `https` only in production.
- Secrets and headers encrypted and never logged.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/alerting/webhook_signature_spec.rb` | Known vector (fixed secret, timestamp and body give a fixed hex), tamper detection |
| `spec/services/alerting/webhook_payload_spec.rb` | Each type matches a JSON fixture exactly (`spec/fixtures/alerting/webhook_*.json`) |
| `spec/services/alerting/channels/webhook_channel_spec.rb` | Headers, signature over sent bytes, status mapping, 410 gone, no redirects |
| `spec/validators/header_list_validator_spec.rb` | Rules, reserved names |
| `spec/requests/dashboard/alert_channels_spec.rb` | Extend: create webhook, secret generated and masked, rotate |
| `spec/system/webhooks_spec.rb` | Add webhook, reveal and copy secret, send test (WebMock) |

## Done when

- [x] Every task below is complete.
- [x] A webhook to a request bin (or a local server with `ALLOW_PRIVATE_TARGETS=true`) receives a signed `test` and `monitor.down` event in development.
- [x] Payload fixtures are committed and match the schema above.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. Extract `HeaderListValidator` from spec 016. Specs green.
2. `WebhookSignature`, `WebhookPayload` with fixtures. Specs.
3. Secrets class, registry line, `WebhookChannel`. Specs.
4. Form partial, secret card, rotate controller, help text. Request and system specs.

## Open questions

None.

## Implementation notes

- **`HeaderListValidator`** (`app/validators/header_list_validator.rb`) holds the header rules and row normalizing.
  `Check::Secrets::Http` (spec 016) and `AlertChannel::Secrets::CustomWebhook` both use it. New copy: "cannot set the
  X header: Upscope sets it" for reserved names.
- **Sender:** `WebhookChannel` reuses the spec 017 pipeline (`ChatChannel` and `WebhookSender`). `WebhookSender` now asks
  the sender for `request_body` (serialized once) and `request_headers(body)`, so the signature covers the exact bytes.
  A 3xx answer fails for good with "Redirects are not followed. Use the final URL." for every channel kind.
- **Event ids:** Crockford base32, 13 characters (`evt_00000000000Z9` for delivery 1001), wide enough for any bigint.
- **`created_at`** in the payload is the delivery's creation time, so a retry repeats it; only the timestamp header and
  signature change.
- **Form:** headers reuse the monitor header rows (`dashboard/checks/_header_row` gained a `field` local). A blank hidden
  row is always sent so removing every header clears them. The signing secret is never accepted from the form.
- **URL rules:** `UrlValidator` (spec 004) plus https only, unless `ALLOW_PRIVATE_TARGETS=true`. The private address
  message says "which Upscope cannot send to" for this field.
- **Help text** examples live in `Alerting::WebhookExample` (payload, Ruby and Node.js).
- **Fixtures:** `spec/fixtures/alerting/webhook_{down,up,ssl,domain}.json`, built from stubbed records with fixed ids.
  The signature spec uses a vector computed with Python's `hmac`, not with our code.
- **Manual check in development** (rolled back): a local receiver (Python, `ALLOW_PRIVATE_TARGETS=true`) got a `test`
  event ("The endpoint answered HTTP 204.") and a `monitor.down` event, both with `User-Agent: Upscope-Webhooks/1`, the
  extra header, and a signature that verified with the channel's secret.
