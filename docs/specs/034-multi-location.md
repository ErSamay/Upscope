# 034: Multi-location checks

| | |
|---|---|
| **Status** | Ready |
| **Phase** | 6 |
| **Depends on** | 033 |
| **Domain** | Monitoring |

## Goal

On plans with `multi_location` (spec 031), a user picks several locations for a monitor (for example
US East, Europe, India). Each location checks the monitor every interval. The monitor goes down only when a
majority of locations agree, so one bad network path does not page anyone. The detail page shows response
time and the last result per location.

## Out of scope

- Running our own servers in each region. This spec defines how a location worker runs and connects. Hosting is a deploy task for the user (`docs/deploy/locations.md`).
- Per-location alert rules ("alert if Europe is down"). Not in v1.
- Per-location uptime numbers. Not in v1 (uptime stays per monitor, from incidents).
- Locations for heartbeat monitors: a heartbeat is pushed to us, so it has no location.

## Concepts

| Term | Meaning |
|---|---|
| Location | A place where checks run. One `bin/jobs` process group with `UPSCOPE_LOCATION=<key>` that works only its own queue |
| Default location | `primary`. Runs on the main jobs server and uses the existing `checks` queue. Every monitor without chosen locations uses it, so nothing changes for them |
| Location queue | `checks` for `primary`, `checks_<key>` for others (for example `checks_eu_central`) |
| Quorum | Locations that must report a failure at the same time for the monitor to fail: `n / 2 + 1` (integer division) of the **fresh** locations. 1 of 1, 2 of 2, 2 of 3, 3 of 4 |
| Fresh | A location whose last result for this monitor is newer than `2 * interval_seconds + VERIFY_DELAY` |

Locations are defined in `config/locations.yml` (key, name, country code, flag emoji). Which ones are live comes from
ENV `ENABLED_LOCATIONS` (comma separated, default `primary`). A location that is listed but not enabled cannot be picked.

## User flow

1. Monitor form, section "Locations" (hidden for heartbeat): checkboxes of enabled locations with flags. Default: only the default location ticked. Choosing more than one needs `multi_location`; on other plans the extra boxes are disabled with "Upgrade".
2. Save. From the next run, each chosen location checks the monitor.
3. The detail page (spec 008) adds a "Locations" card: per location, a status dot from its last result, last checked, and the 24h average response time. The response time chart gets a location filter (All, or one location).
4. A down incident's timeline shows which locations failed: "Down from Europe, India. US East up."

## Pages and UI

No new routes. The monitor form permits `location_keys: []`. The API (spec 030) adds `location_keys` to the monitor object and body.

### Components

| Component | File | Used for |
|---|---|---|
| `Checks::LocationPickerComponent` | `app/components/checks/location_picker_component.rb` | Form checkboxes |
| `Checks::LocationsCardComponent` | `app/components/checks/locations_card_component.rb` | Detail page card |

Copy: `config/locales/en/locations.en.yml` (location names come from the YAML, labels and hints here).

## Data

### Migrations

1. `AddLocationKeysToChecks`: `location_keys string[] not null default '{}'`. Empty means the default location only. Safe.
2. `AddLocationToCheckResults`: `location string` nullable on the partitioned parent. `ALTER TABLE ... ADD COLUMN` on a partitioned table with no default is a metadata-only change. `strong_migrations` allows `add_column` without a default. Null means `primary` (all rows before this spec).
3. `CreateCheckLocationStates`.

`check_location_states`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | bigint | no | | PK |
| `check_id` | bigint | no | | FK, `on_delete: :cascade` |
| `location` | string | no | | |
| `passed` | boolean | no | | Last result at this location |
| `checked_at` | timestamptz | no | | |
| `response_time_ms` | integer | yes | | |
| `error_code` | string | yes | | |

Unique index (`check_id`, `location`).

### Models

- `Check`: `validates :location_keys` each in `Monitoring::Locations.enabled_keys`, no duplicates, at most 5. `effective_locations` returns `location_keys` or `["primary"]`, filtered by the plan gate (without `multi_location`, only the first chosen key, else `primary`). `has_many :location_states, class_name: "CheckLocationState"`.
- `CheckLocationState`: `belongs_to :check`. Scope `fresh_for(check, now)`.

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Monitoring::Locations` | `app/models/monitoring/locations.rb` | Loads YAML, `enabled_keys`, `current` (from `UPSCOPE_LOCATION`, default `primary`), `queue_for(key)` |
| `Monitoring::Quorum` | `app/models/monitoring/quorum.rb` | Pure: location states plus `now` and interval to an aggregate `passed` and the list of failing and passing locations |
| `Monitoring::ApplyLocationResult` | `app/services/monitoring/apply_location_result.rb` | Wraps `ApplyResult` for multi-location monitors |

### Scheduling changes (spec 005)

- `ClaimDueChecks` returns `id` and `location_keys` (`RETURNING id, location_keys`).
- `ScheduleDueChecksJob` enqueues one `RunCheckJob` per effective location: `RunCheckJob.set(queue: Monitoring::Locations.queue_for(key)).perform_later(id, key)`.
  The plan filter needs the account plan: the claim query joins `accounts` and returns `plan_key` too, so no extra query per check.
- `RunCheckJob#perform(check_id, location = "primary")`. The concurrency key becomes `"#{check_id}:#{location}"`.
- Stale job guard: if the job starts more than `interval_seconds` after it was enqueued (`enqueued_at`), it discards itself. A slow or offline location never runs old work.
- `RunCheckJob` raises if `location != Monitoring::Locations.current` (a job on the wrong worker is a deploy bug, not a target failure).

### Running and applying

- `RunCheck` passes `location` to `ApplyResult`. The `check_results` row and `details` get the location.
- Single location monitors (only `primary` or one location): unchanged path. `ApplyResult` works as in spec 005.
- Multi-location monitors go through `ApplyLocationResult`, in one transaction:
  1. `check.lock!`.
  2. Insert the result row with `location`, record stats (stats stay per monitor, all locations mixed).
  3. Upsert this location's `check_location_states` row.
  4. `aggregate = Monitoring::Quorum.call(states.fresh, now)`: `passed = failing_count < quorum`.
  5. Feed the aggregate into `StatusMachine.next` as one outcome, exactly like a single location result. With 3 locations, two failing locations report one after the other: the first report reaches quorum (verifying), the second keeps quorum (down). Confirmation now means "quorum held for two reports in a row".
  6. The transition's outcome `details` include `failing_locations` and `passing_locations`. `OpenIncident` stores them in the incident event.
- Verify delay: on `verifying`, `next_check_at` moves up as in spec 005, so every location re-checks soon.

### Freshness fallback

If fewer than 2 locations are fresh (others offline), quorum is computed over the fresh ones only. If **none** is fresh,
nothing changes and an admin warning is logged. `Monitoring::Locations.health` returns, per location, the newest
`checked_at` across all its states. Spec 036 shows it on the admin dashboard.

### Running a location worker

The main jobs server keeps `config/queue.yml` from spec 005 unchanged (its checks worker serves `checks`, which is `primary`).

A remote location runs only a checks worker, with a second config file `config/queue_location.yml`:

```yaml
production:
  workers:
    - queues: [ <%= ENV.fetch("UPSCOPE_LOCATION") == "primary" ? "checks" : "checks_#{ENV.fetch("UPSCOPE_LOCATION")}" %> ]
      threads: <%= ENV.fetch("CHECK_THREADS", 10) %>
      polling_interval: 0.1
```

Start it with `UPSCOPE_LOCATION=eu_central SOLID_QUEUE_CONFIG=config/queue_location.yml SOLID_QUEUE_SKIP_RECURRING=true bin/jobs`.
Both ENV names are verified in solid_queue 1.7.2 (`lib/solid_queue/configuration.rb` reads `SOLID_QUEUE_CONFIG` and
`SOLID_QUEUE_SKIP_RECURRING`). The ERB computes the queue name inline because the file is read before app classes load.
The agent checks in the same source whether a config with no `dispatchers` key starts a default dispatcher, and if it does,
sets `dispatchers: []` explicitly. Remote locations must not dispatch or schedule: the main server does that.

It connects to the same primary and queue databases over TLS (`sslmode=verify-full`). Each result is a few round trips to the
database; at 100 ms of latency that is fine for v1 scale. `docs/deploy/locations.md` (task 6) describes setup: server per region,
ENV, firewall to the database, and how to add a location to `ENABLED_LOCATIONS` only after its worker runs.

## Edge cases

| Case | Expected behavior |
|---|---|
| Monitor with only `primary` | Same as before. No location state rows |
| 2 locations, 1 fails | Quorum 2: not failing. Monitor stays up. Location card shows the failing one red |
| 3 locations, 2 fail | Quorum 2: verifying, then down on the next failing report |
| Location worker offline 10 minutes | Its state goes stale, quorum uses the rest. Admin dashboard shows it offline |
| Plan downgraded | `effective_locations` returns one location. States of other locations go stale and are ignored |
| Location removed from `ENABLED_LOCATIONS` | Validation fails on next edit. `effective_locations` drops unknown keys, falls back to `primary` |
| Job for `eu_central` lands on the primary worker | Raises. Visible in Mission Control |
| Results from 3 locations in the same second | Row lock on the check serializes them |

## Security

- The SSRF guard (spec 005) runs on every location worker. `ALLOW_PRIVATE_TARGETS` must be false there too. The deploy doc says so.
- Location keys are validated against the YAML. Queue names are never built from user input without that check.
- Remote workers hold database credentials: least privilege is a deploy task, noted in the doc.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/monitoring/locations_spec.rb` | YAML, enabled keys from ENV, queue names |
| `spec/models/monitoring/quorum_spec.rb` | 1 to 5 locations, stale ones ignored, none fresh |
| `spec/models/check_spec.rb` | Extend: `location_keys` validation, `effective_locations` with and without the feature |
| `spec/jobs/monitoring/schedule_due_checks_job_spec.rb` | Extend: one job per location on the right queue |
| `spec/jobs/monitoring/run_check_job_spec.rb` | Extend: wrong location raises, stale job discarded, concurrency key |
| `spec/services/monitoring/apply_location_result_spec.rb` | States upserted, quorum transitions, incident event has locations |
| `spec/components/checks/locations_card_component_spec.rb` | Renders states |
| `spec/system/multi_location_spec.rb` | Team plan picks 3 locations, detail page shows the card (results created by factories) |

## Done when

- [ ] Every task below is complete.
- [ ] In development with `ENABLED_LOCATIONS=primary,dev_two` and a second `bin/jobs` with `UPSCOPE_LOCATION=dev_two`, a monitor with both locations shows two location rows.
- [ ] All tests listed above exist and pass.
- [ ] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. `config/locations.yml` (include a `dev_two` entry for development), `Locations`, `Quorum`. Specs.
2. Migrations, `Check` changes, `CheckLocationState`. Specs.
3. Claim, schedule and job changes. Specs.
4. `ApplyLocationResult`, incident event details. Specs.
5. Form picker, detail card, chart filter, API field. Specs.
6. `queue.yml` change, `docs/deploy/locations.md`, ENV keys in `.env.example`. System spec.

## Open questions

None.

## Implementation notes

None yet.
