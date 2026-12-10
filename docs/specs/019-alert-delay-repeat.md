# 019: Alert rules: delay and repeat

| | |
|---|---|
| **Status** | Done |
| **Phase** | 3 |
| **Depends on** | 018 |
| **Domain** | Alerting |

## Goal

Per monitor and per channel, a user can delay the down alert ("only tell me if it is still down after 5 minutes")
and repeat it while the incident is open ("remind me every 30 minutes"). This cuts noise from short blips and
makes long outages hard to miss. It matches UptimeRobot's "Notification repeat and delay" dialog from the research.

## Rules

| Rule | Detail |
|---|---|
| Delay | Down alert is sent only if the incident is still open `delay_minutes` after it **opened** (not after `started_at`) |
| Up after no down | If a channel never got the down alert for an incident (delayed and the incident resolved first, or skipped), it gets **no** up alert either |
| Repeat | After a down alert is sent, send it again every `repeat_minutes` while the incident is open |
| Repeat limit | At most `MAX_REPEATS = 48` repeats per incident and channel |
| Repeat text | Subject and title say "Still down: {name} (for 1h 30m)" |
| Expiry reminders | Not affected by delay or repeat |
| Storm protection | Spec 020 may suppress delayed and repeated alerts too |

## Out of scope

- Escalation policies (alert person B if A does not react). Not in v1.
- Acknowledge to stop repeats. Not in v1. Pausing the monitor stops them.
- Quiet hours. Not in v1.

## User flow

1. On the monitor form, the Notify card lists channels. A checked channel row shows its rule summary, for example "Immediately, no repeat", and a gear button.
2. The gear opens a modal "Notification repeat and delay" with two selects:
   - "Notify after": Immediately, 1, 2, 3, 5, 10, 15, 30 minutes, 1 hour.
   - "Repeat every": Never, 5, 10, 15, 30 minutes, 1, 2, 6, 12, 24 hours.
3. The user saves the modal (client side only), then saves the form. The rule is stored for that monitor and channel.
4. Monitor goes down. With "after 5 minutes": no alert for a 2 minute blip. A 20 minute outage alerts at 5 minutes, then repeats.

## Pages and UI

### Form changes (spec 007 Notify card)

- Each channel row: checkbox, icon, name, rule summary text (muted), gear button (`ui--modal`).
- One modal per row, with fields `check[channel_rules][<channel_id>][delay_minutes]` and `[repeat_minutes]`.
- Stimulus `checks--channel-rule` updates the summary text when the modal selects change.
- Defaults: Immediately, Never.

### Incident timeline

New event kinds:

| Kind | Text |
|---|---|
| `alert_delayed` | Alert to {channel} scheduled for {time} (delay {n} min) |
| `alert_cancelled` | Alert to {channel} cancelled: monitor recovered before the delay ended |
| `alert_sent` with `sequence > 0` | Reminder {n} sent to {channel} |

### Copy

Delay and repeat option labels, summary texts ("After 5 min, repeat every 30 min"), modal title and help:
"Wait before alerting to skip short blips. Repeat to keep reminding the team while the monitor is down."

## Data

### Migrations

1. `AddRulesToCheckAlertChannels`:

| Column | Type | Null | Default |
|---|---|---|---|
| `delay_minutes` | integer | no | `0` |
| `repeat_minutes` | integer | no | `0` (never) |

2. `AddDeliverAfterToAlertDeliveries`: `deliver_after timestamptz` (nullable).

Both add columns with constant defaults: safe on PostgreSQL 11+.

### Model changes

- `CheckAlertChannel`: `DELAYS = [0, 1, 2, 3, 5, 10, 15, 30, 60]`, `REPEATS = [0, 5, 10, 15, 30, 60, 120, 360, 720, 1440]`. Validations: inclusion.
- `AlertDelivery`: status enum adds `cancelled`.
- `IncidentEvent` kinds add `alert_delayed`, `alert_cancelled`.

## Backend

### `Alerting::Dispatch` changes (down event from an incident)

For each wanted channel, read its `CheckAlertChannel` rule:

1. `delay_minutes = 0`: as before.
2. `delay_minutes > 0`: create the delivery with `deliver_after = incident.created_at + delay`, enqueue `DeliverAlertJob.set(wait_until: deliver_after)`, write `alert_delayed`.

### `Alerting::Deliver` changes

Before sending, for incident sources:

| Event | Check | If it fails |
|---|---|---|
| `down` | Incident still open | Status `cancelled`, event `alert_cancelled` (only for `sequence = 0`). Repeats just stop |
| `up` | A `down` delivery with `sequence = 0` for the same incident and channel has status `sent` | Status `skipped`, reason "No down alert was sent", no timeline event |

After a successful `down` send, if `repeat_minutes > 0` and `sequence < MAX_REPEATS`:
enqueue `Alerting::RepeatAlertJob.set(wait: repeat_minutes.minutes).perform_later(incident_id, channel_id, sequence + 1)`.

### `Alerting::RepeatAlertJob` (`alerts` queue)

1. Load the incident. If resolved or missing: stop.
2. Load the `CheckAlertChannel`. If the channel was unlinked from the monitor, or the rule changed to "never": stop.
3. Create the delivery `(incident, channel, down, sequence)`. The unique index makes a duplicate job a no-op (`RecordNotUnique`: stop).
4. Deliver it with `Alerting::Deliver` (inline in this job, not another job).

### Message changes

`Alerting::MessageBuilder` for `down` with `sequence > 0`: title "Still down: {name}", adds field "Down for" with the current duration.
Webhook payload (spec 018): add `"reminder": n` (0 for the first alert) to `monitor.down`. Additive within version 1.

### Rule changes while an incident is open

- Delay changed: already scheduled deliveries keep their time. New incidents use the new rule.
- Repeat changed to never: the next `RepeatAlertJob` sees it and stops.
- Repeat interval changed: takes effect after the next reminder.

## Edge cases

| Case | Expected behavior |
|---|---|
| 2 min outage, delay 5 | Down cancelled at 5 min, no up alert, timeline shows cancelled |
| 20 min outage, delay 5, repeat 10 | Down at 5, reminders at 15. Resolves at 20: up alert sent |
| Incident lasts 3 days, repeat 5 min | 48 reminders, then silence until resolved (up alert still sent) |
| Job for a delayed alert runs twice | Second run finds status not pending, no-op |
| Monitor paused during delay | Incident resolved as `paused`, delayed down cancelled, no up |
| Channel disabled (spec 017) during repeats | Deliveries skipped by `wants?`; repeats stop |
| Server restarts during delay | Solid Queue keeps the scheduled job in the database, it runs on time |

## Security

- Rule values come from allow lists. Channel ids in `channel_rules` filtered to the account (same as spec 007 sync).

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/check_alert_channel_spec.rb` | Extend: allow lists |
| `spec/services/alerting/dispatch_spec.rb` | Extend: delayed delivery time, event, immediate unchanged |
| `spec/services/alerting/deliver_spec.rb` | Extend: cancelled when resolved, up skipped without sent down, repeat scheduled, max repeats |
| `spec/jobs/alerting/repeat_alert_job_spec.rb` | Stops on resolve, unlink, rule never. Duplicate safe |
| `spec/services/alerting/message_builder_spec.rb` | Extend: reminder title and duration |
| `spec/services/alerting/webhook_payload_spec.rb` | Extend: `reminder` field |
| `spec/services/alerting/sync_check_channels_spec.rb` | Extend: saves rules, ignores foreign ids |
| `spec/system/alert_rules_spec.rb` | Set delay and repeat in the modal, summary updates, values saved |
| `spec/integration/alert_timeline_spec.rb` | With `travel_to` and `perform_enqueued_jobs`: the edge cases table rows 1, 2 and 3 end to end |

## Done when

- [x] Every task below is complete.
- [x] The three end-to-end timeline cases pass.
- [x] The modal looks and works like the research screenshot, in Upscope's theme.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. Migrations, model constants and enums. Specs.
2. `Dispatch` delay path, `Deliver` checks, cancel and skip rules. Specs.
3. `RepeatAlertJob`, message and payload changes. Specs.
4. Form rows, modal, `checks--channel-rule`, `SyncCheckChannels` rules. Request and system specs.
5. End-to-end timeline spec.

## Open questions

None.

## Implementation notes

- Migrations `20261210200401` (rules on `check_alert_channels`) and `20261210200402` (`alert_deliveries.deliver_after`).
- `Alerting::Dispatch` reads delays in one query and only for `down` from an incident. Immediate jobs go out with
  `perform_all_later`; delayed ones with `set(wait_until:)`. The `alert_delayed` event stores `deliver_after` (UTC ISO 8601)
  and `delay_minutes`.
- `Alerting::Deliver` holds `MAX_REPEATS = 48`. The cancel and skip rules run before the channel's own skip reason.
  `alert_sent` events now store `sequence`, which the timeline uses for "Reminder n sent to ...".
- `Alerting::RepeatAlertJob` also stops when the channel no longer wants down alerts or is disabled (`wants?`).
  A retryable failure of a reminder continues in `DeliverAlertJob` with its usual waits.
- Reminder emails use the subject "[Down] Still down: {name} (for {duration})". Chat and webhook titles use
  "Still down: {name} (for {duration})" and add a "Down for" field.
- The form keeps submitted rules after a validation error (`form_channel_rules`). Rules outside the allow lists are
  dropped by `Alerting::SyncCheckChannels.rule`.
- `spec/integration/alert_timeline_spec.rb` steps time to each due job, so it runs the 3 day case (48 reminders) in about a second.
