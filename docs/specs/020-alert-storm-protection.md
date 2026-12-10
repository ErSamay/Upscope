# 020: Alert storm protection

| | |
|---|---|
| **Status** | Done |
| **Phase** | 3 |
| **Depends on** | 019 |
| **Domain** | Alerting |

## Goal

When many monitors fail together (a shared server, network or provider outage), Upscope sends **one**
"storm" alert instead of dozens, then one summary when the storm is over. Individual alerts resume
after the storm. The feature is off by default and set per account.

## How it works

| Phase | What happens |
|---|---|
| Normal | Each incident alerts as usual (specs 007, 017 to 019) |
| Storm starts | An incident opens and the account now has at least the threshold of incidents opened within the time window. A storm record opens. All incidents from the window join it. One "storm started" alert goes to every channel linked to any of those monitors, **once per channel** |
| During the storm | New incidents join the storm. Their down alerts, delayed alerts and repeats are suppressed. Up alerts of storm incidents are suppressed too |
| Storm ends | No new incident joined for one full window. One "storm ended" summary goes to the same channels: how many went down, how many are back, which are still down |
| After the storm | Storm incidents still open behave normally from now on: their up alert **is** sent when they recover (the user was told they were down in the summary) |

Alerts that were already sent before the storm started are not undone.

## Out of scope

- Grouping by monitor groups ("storm per group"). Spec 025 adds groups; this option comes later.
- Automatic root cause guess (for example "all on the same IP"). Not in v1.

## User flow

1. On Integrations, a card "Alert storm protection" (above the channel list): toggle, threshold (number or percent of active monitors), time window slider.
2. The user enables it: threshold 5 monitors, window 5 minutes.
3. A data center fails: 30 monitors go down within 2 minutes. The team gets 4 normal alerts, then one "Alert storm: 5 monitors went down in 5 minutes" (listing them), and nothing more for the other 25.
4. 40 minutes later things recover and nothing new fails for 5 minutes. One summary: "Alert storm ended. 30 monitors went down. 28 are back up. 2 are still down: api.x.com, db.x.com."

## Pages and UI

### Settings card (Integrations page)

| Field | Input | Rules | Default |
|---|---|---|---|
| Enabled (`storm_protection_enabled`) | toggle | | off |
| Threshold type (`storm_threshold_type`) | select: "monitors", "% of active monitors" | | monitors |
| Threshold (`storm_threshold_value`) | number | monitors: 2 to 1000. Percent: 1 to 100 | 5 |
| Time window (`storm_window_seconds`) | range slider with labels 1, 5, 10, 15 min | 60 to 900, step 60 | 300 |

- Form posts to `PATCH /integrations/storm_protection` (`Dashboard::StormProtectionsController#update`, singular resource).
  Declare the route **before** `resources :alert_channels` so it is not read as an id.
- Help text: "When many monitors fail at the same time, send one grouped alert instead of one per monitor."
- Only `owner` and `admin` can change it (`StormProtectionPolicy`).

### Incidents

- Incident detail shows a badge "Part of alert storm #12" linking to the storms list filter, when `alert_storm_id` is set.
- Timeline event `alert_suppressed`: "Alert to {channel} suppressed by alert storm protection".

### Alert storms list

`/incidents?storm_id=12` filters incidents of a storm. No separate storms page in v1.

## Data

### Migrations

1. `AddStormSettingsToAccounts`: `storm_protection_enabled boolean not null default false`, `storm_threshold_type string not null default 'count'`,
   `storm_threshold_value integer not null default 5`, `storm_window_seconds integer not null default 300`.
2. `CreateAlertStorms`:

| Column | Type | Null | Notes |
|---|---|---|---|
| `id` | bigint | no | PK |
| `account_id` | bigint | no | FK, cascade |
| `started_at` | timestamptz | no | Time of the first incident in the window |
| `last_incident_at` | timestamptz | no | Updated when an incident joins |
| `ended_at` | timestamptz | yes | Null while active |
| `incidents_count` | integer | no | default 0 |

   Unique partial index: one active storm per account (`account_id` where `ended_at IS NULL`).
3. `AddAlertStormToIncidents`: `add_reference :incidents, :alert_storm, foreign_key: { on_delete: :nullify }`, index concurrently, FK validated in a second migration (`strong_migrations` steps).
4. `AddAlertStormToAlertDeliveries`: same pattern, and replace the check constraint from spec 015 with one that allows exactly one of `incident_id`, `expiry_reminder_id`, `alert_storm_id`
   (add new constraint `validate: false`, validate, then remove the old one; each in its own migration).
   Unique partial index (`alert_storm_id`, `alert_channel_id`, `event`) where `alert_storm_id IS NOT NULL`.

### Models

- `AlertStorm`: `belongs_to :account`, `has_many :incidents`. Scopes `active`, `ended`.
- `Account`: settings validations, `storm_threshold_for(active_checks_count)` returns the count threshold (percent rounded up, at least 2).
- `AlertDelivery`: `belongs_to :alert_storm, optional: true`. Event enum adds `storm_started`, `storm_ended`.
- `AlertChannel#wants?`: storm events follow `notify_down` (a channel that wants down alerts wants storm alerts).
- `IncidentEvent` kinds add `alert_suppressed`.

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Alerting::StormGuard` | `app/services/alerting/storm_guard.rb` | Called for each new incident before dispatch. Returns `:normal` or `:suppressed` |
| `Alerting::CloseStormsJob` | `app/jobs/alerting/close_storms_job.rb` | Every minute: ends quiet storms and dispatches summaries |
| `Alerting::StormSummary` | `app/models/alerting/storm_summary.rb` | Counts and lists for messages |

### `Alerting::StormGuard#call(incident)`

All inside one transaction with `SELECT pg_advisory_xact_lock(<account_id>)`, so incidents opening at the same moment are counted one at a time per account.

1. Protection off: return `:normal`.
2. Active storm exists: join it (`incident.alert_storm_id`, `last_incident_at = now`, `incidents_count += 1`). Return `:suppressed`.
3. Count incidents of the account with `created_at >= now - window` (including this one).
4. Below the threshold: return `:normal`.
5. Reached: create the storm (`started_at` = earliest of those incidents' `created_at`), attach all of them, then after commit dispatch `storm_started` to the union of channels linked to those monitors (one delivery per channel). Return `:suppressed`.

### Hook changes

- `Monitoring::Hooks` on `went_down?`: after `OpenIncident`, call `StormGuard`. Dispatch the down alert only when `:normal`.
- `Alerting::Deliver` and `RepeatAlertJob`: skip with status `skipped` and event `alert_suppressed` when the incident belongs to an **active** storm (covers delayed and repeated alerts of incidents that were alerted just before the storm).
- `up` for a storm incident: suppressed while the storm is active. After the storm ended, sent normally, and the spec 019 rule "no up without a sent down" does **not** apply to incidents with `alert_storm_id` (the summary told the user).

### `Alerting::CloseStormsJob` (recurring `every minute`, `alerts` queue)

For each active storm with `last_incident_at < now - account.storm_window_seconds`:

1. In a transaction with the same advisory lock: set `ended_at = now`.
2. After commit: dispatch `storm_ended` to the channels that received `storm_started`.

### Messages

| Event | Title | Text |
|---|---|---|
| `storm_started` | "Alert storm: {n} monitors went down in {window}" | Up to 10 monitor names with causes, then "and {m} more". Link to `/incidents?storm_id=` |
| `storm_ended` | "Alert storm ended" | "{total} monitors went down. {back} are back up. {still} are still down: {names}" |

Email subjects: `[Storm] {n} monitors are down`, `[Storm over] {back} of {total} monitors are back up`.
Webhook types (spec 018): `storm.started`, `storm.ended` with a `storm` object (`id`, `started_at`, `ended_at`, `incidents_count`, `monitors: [{ id, name, status }]`).

## Edge cases

| Case | Expected behavior |
|---|---|
| Threshold 5, four incidents in the window | Four normal alerts, no storm |
| Fifth incident in the window | Storm opens, fifth alert suppressed, one storm alert per channel |
| 30 incidents open in the same second | Advisory lock serializes them: exactly one storm, no duplicates |
| Percent threshold 10% with 12 active monitors | Threshold 2 (rounded up, minimum 2) |
| Monitor recovers during storm, then fails again | Its new incident joins the storm (suppressed) |
| Storm active for 3 hours with steady new failures | Still one storm. Summary at the end |
| Protection turned off during a storm | Active storm still ends normally. New incidents alert normally |
| Channel linked only to monitors outside the storm | Gets no storm alerts |

## Security

- Settings changes limited to owner and admin.
- No new input reaches SQL. The advisory lock key is the integer account id.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/account_spec.rb` | Extend: settings validations, `storm_threshold_for` |
| `spec/services/alerting/storm_guard_spec.rb` | Off, below threshold, reaching threshold attaches window incidents, joining active storm, percent mode |
| `spec/services/alerting/storm_guard_lock_spec.rb` | The advisory lock statement runs with the account id before any count (assert on the SQL log). Two sequential calls at the threshold create one storm |
| `spec/jobs/alerting/close_storms_job_spec.rb` | Ends quiet storms only, dispatches summary once |
| `spec/services/alerting/deliver_spec.rb` | Extend: suppression of delayed, repeated and up alerts during storm, up after storm |
| `spec/services/alerting/message_builder_spec.rb` | Extend: storm messages, "and more" |
| `spec/services/alerting/webhook_payload_spec.rb` | Extend: storm events |
| `spec/requests/dashboard/storm_protections_spec.rb` | Update, validation, policy |
| `spec/integration/alert_storm_spec.rb` | End to end with `travel_to`: rows 1, 2 and the summary |

A real multi-thread test would need tests without transactions and table cleanup between examples. That cleanup is a destructive
database action (guardrail 4), so it is not used. The lock test above proves the lock is taken; PostgreSQL guarantees the rest.

## Done when

- [x] Every task below is complete.
- [x] End-to-end storm test passes.
- [x] Without protection enabled, every earlier alert test passes unchanged.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. Migrations in `strong_migrations` safe steps. Models and validations. Specs.
2. `StormGuard` with advisory lock. Specs including the lock spec.
3. Hook, `Deliver` and `RepeatAlertJob` suppression rules. Specs.
4. `CloseStormsJob`, `recurring.yml` entry, `StormSummary`, messages, emails, webhook types. Specs.
5. Settings card, controller, policy, incident badge, `storm_id` filter. Request specs.
6. End-to-end spec.

## Open questions

None.

## Implementation notes

- Migrations `20261210200501` to `20261210200511`, one `strong_migrations` step each, no `safety_assured`:
  settings, `alert_storms`, then for incidents and for deliveries: column (index built concurrently),
  foreign key with `validate: false`, validate. The delivery check became
  `num_nonnulls(incident_id, expiry_reminder_id, alert_storm_id) = 1` (`alert_deliveries_one_of_three_sources`),
  added unvalidated, validated, then the old `alert_deliveries_one_source` was removed (approved by the user).
- Storm deliveries cascade with their storm (not nullify), so no delivery can lose its only source.
- Threshold types are stored as `count` and `percent`. "Active monitors" means monitors that are not paused.
- `Alerting::DispatchStorm` sends storm alerts. `storm_ended` goes to the channels whose `storm_started` row is
  sent or pending.
- Suppressed down reminders keep their schedule, so reminders resume after the storm. Suppressed alerts write
  `alert_suppressed` with the reason "Suppressed by alert storm protection".
- The new incident that a storm suppresses gets no delivery rows at all (the hook does not dispatch), as the spec says.
- The lock uses `connection.execute`: `pg_advisory_xact_lock` returns `void`, which Rails cannot type.
- Storm emails reuse the chat message text: one `AlertMailer#storm` for both events.
- Webhook storm events send `monitor: null` and a `storm` object with `url`.
