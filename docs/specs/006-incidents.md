# 006: Incidents

| | |
|---|---|
| **Status** | Done |
| **Phase** | 1 |
| **Depends on** | 005 |
| **Domain** | Incidents |

## Goal

When a monitor goes down, Upscope opens an incident. When it comes back up, the incident is resolved.
Users see all incidents in a list, filter ongoing and resolved ones, and open an incident to see its
cause and timeline. Incidents are the source of downtime for uptime math (spec 000 §8).

## Out of scope

- Sending alerts. Spec 007 adds the alert hook and timeline entries for alerts.
- Comments and root cause notes on incidents. Later (UptimeRobot keeps this for paid plans).
- Resolving because of pause. The service supports the `paused` reason, spec 009 calls it.
- Incidents on status pages. Spec 021.
- Uptime numbers. Spec 008.

## User flow

1. A monitor goes from "Verifying" to "Down". An incident opens, with `started_at` = the first failed check.
2. The user opens "Incidents" in the sidebar. The incident shows on top with a red "Ongoing" badge.
3. The user clicks it. The detail page shows the monitor, cause ("Timeout", "HTTP 503"), start time, duration so far, and the timeline.
4. The monitor recovers. The incident becomes "Resolved", with an end time and total duration. Open pages update without reload.

## Pages and UI

### Routes

In `config/routes/dashboard.rb`, inside the `dashboard` module scope:

```ruby
resources :incidents, only: %i[index show]
```

| Method | Path | Controller#action | Page or result |
|---|---|---|---|
| GET | `/incidents` | `Dashboard::IncidentsController#index` | List. Params: `status` (`ongoing`, `resolved`), `page` |
| GET | `/incidents/:id` | `Dashboard::IncidentsController#show` | Detail |

### Navigation

Add after Monitors: `Item.new(key: :incidents, label_key: "dashboard.nav.incidents", icon: "shield-exclamation", path_helper: :incidents_path)`.
Copy icon `shield-exclamation`.

### List page

- Title "Incidents".
- Tabs above the table: "All", "Ongoing", "Resolved". Plain links that set `status`. Active tab styled. Unknown `status` values show "All".
- Table, 25 per page, newest `started_at` first:

| Column | Content |
|---|---|
| Status | Badge "Ongoing" (`down` tone) or "Resolved" (`up` tone) |
| Monitor | Check name, link to the incident |
| Root cause | Error label from `Monitoring::ErrorCodes` (spec 005), for example "HTTP 503" |
| Started | Date and time in the user's timezone, `%b %-d, %Y %H:%M` |
| Duration | `Incidents::DurationLabel` (below). Ongoing shows "Ongoing for 12m" |

- Empty state for "All": title "No incidents", body "When a monitor goes down, you will see it here." For the other tabs: "No ongoing incidents" or "No resolved incidents".

### Detail page

- Title: "Incident on {check name}". Status badge next to the title.
- Page action: secondary button "Open monitor" to `edit_check_path(check)`. Spec 008 changes it to the detail page.
- Card "Summary":

| Label | Value |
|---|---|
| Monitor | Name and target URL |
| Root cause | Error label, and the error message in muted text if present |
| Started | Date and time, user timezone |
| Resolved | Date and time, or "Not yet" |
| Duration | Duration label |
| Resolved because | "Monitor is up again" (`recovered`), "Monitor was paused" (`paused`). Hidden while ongoing |

- Card "Details" from the incident's `details`: resolved IP, final URL, HTTP status code. Rows without a value are hidden.
- Card "Timeline": events, newest first, each with an icon, text and time.

| Event kind | Icon | Text |
|---|---|---|
| `opened` | `x-circle` (down color) | Monitor went down. Cause: {label} |
| `resolved` | `check-circle` (up color) | Monitor is up again. Down for {duration} |

Spec 007 adds alert events to this list.

### Live updates

- Both pages call `turbo_refreshes_with method: :morph, scroll: :preserve` in the head (layout `content_for :head`).
- List page: `turbo_stream_from Current.account, :incidents`.
- Detail page: `turbo_stream_from incident`.
- `Incidents::OpenIncident` and `Incidents::ResolveIncident` call `broadcast_refresh_later_to` on both streams after commit.

### Components and helpers

| Name | File | Used for |
|---|---|---|
| `Incidents::DurationLabel` | `app/models/incidents/duration_label.rb` | Seconds to text: `45s`, `12m`, `2h 13m`, `3d 4h`. Two largest units, no zeros (`2h`, not `2h 0m`) |
| `Incidents::StatusBadgeComponent` | `app/components/incidents/status_badge_component.rb` | Ongoing or Resolved badge |
| `Incidents::TimelineComponent` | `app/components/incidents/timeline_component.rb` | Renders events. Each kind is rendered by a small method or partial, so spec 007 can add kinds without changing the others |
| `Ui::TabsComponent` | `app/components/ui/tabs_component.rb` | Link tabs with an active one. Reused later |

### Copy

`config/locales/en/incidents.en.yml`, including:

| Key | Text |
|---|---|
| `dashboard.nav.incidents` | Incidents |
| `dashboard.incidents.index.title` | Incidents |
| `dashboard.incidents.index.tabs.all` / `ongoing` / `resolved` | All / Ongoing / Resolved |
| `dashboard.incidents.show.title` | Incident on %{name} |
| `incidents.status.ongoing` / `resolved` | Ongoing / Resolved |
| `incidents.ongoing_for` | Ongoing for %{duration} |
| `incidents.resolution.recovered` | Monitor is up again |
| `incidents.resolution.paused` | Monitor was paused |
| `incidents.events.opened` | Monitor went down. Cause: %{cause} |
| `incidents.events.resolved` | Monitor is up again. Down for %{duration} |

## Data

### Tables

`incidents`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | bigint | no | | PK |
| `account_id` | bigint | no | | FK to `accounts`, `on_delete: :cascade` |
| `check_id` | bigint | no | | FK to `checks`, `on_delete: :cascade` |
| `started_at` | timestamptz | no | | First failed result of the streak |
| `resolved_at` | timestamptz | yes | | Null while ongoing |
| `resolution` | string | yes | | Enum: `recovered`, `paused`. Null while ongoing |
| `cause_code` | string | no | | Error code from spec 005 |
| `cause_message` | string | yes | | Max 500 |
| `status_code` | integer | yes | | HTTP status of the confirming failure |
| `details` | jsonb | no | `{}` | Copy of the outcome `details` |
| `created_at`, `updated_at` | timestamptz | no | | |

Indexes:

- `index_incidents_one_open_per_check`: unique on (`check_id`) `WHERE resolved_at IS NULL`. The database makes two open incidents for one check impossible.
- `index_incidents_on_account_id_and_started_at` on (`account_id`, `started_at DESC`).
- `index_incidents_on_check_id_and_started_at` on (`check_id`, `started_at DESC`). Used by spec 008.

Check constraint `incidents_resolved_after_started`: `resolved_at IS NULL OR resolved_at >= started_at`.

`incident_events`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | bigint | no | | PK |
| `incident_id` | bigint | no | | FK, `on_delete: :cascade`, indexed |
| `kind` | string | no | | Enum: `opened`, `resolved`. Spec 007 adds more |
| `occurred_at` | timestamptz | no | | |
| `data` | jsonb | no | `{}` | Kind-specific values |
| `created_at` | timestamptz | no | | No `updated_at`: events never change |

Index on (`incident_id`, `occurred_at DESC`).

### Migrations

1. `CreateIncidents`. New table. Partial unique index and check constraint inside `create_table` / `add_check_constraint` in the same migration. No `strong_migrations` concerns for a new table.
2. `CreateIncidentEvents`.

### Models

| Model | File | Associations | Validations | Scopes |
|---|---|---|---|---|
| `Incident` | `app/models/incident.rb` | `belongs_to :account`, `belongs_to :check`, `has_many :events, class_name: "IncidentEvent", dependent: :delete_all` | `started_at`, `cause_code` present. `resolution` present when `resolved_at` present | `ongoing` (`resolved_at: nil`), `resolved`, `recent_first`, `overlapping(range)` (`started_at < range.end AND (resolved_at IS NULL OR resolved_at > range.begin)`) |
| `IncidentEvent` | `app/models/incident_event.rb` | `belongs_to :incident` | `kind`, `occurred_at` present | `newest_first` |

`Incident` methods: `ongoing?`, `duration_seconds(now: Time.current)` (until `resolved_at` or `now`).
`Check`: add `has_many :incidents`, `has_one :open_incident, -> { ongoing }, class_name: "Incident"`.
`Account`: add `has_many :incidents`.

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Incidents::OpenIncident` | `app/services/incidents/open_incident.rb` | Create the incident and its `opened` event |
| `Incidents::ResolveIncident` | `app/services/incidents/resolve_incident.rb` | Close the open incident and add the `resolved` event |
| `Incidents::BroadcastIncident` | `app/services/incidents/broadcast_incident.rb` | Refresh broadcasts for list and detail streams |
| `Monitoring::Hooks` | `app/services/monitoring/hooks.rb` | Now calls the two services |
| `Dashboard::IncidentsController` | `app/controllers/dashboard/incidents_controller.rb` | `index`, `show` |
| `IncidentPolicy` | `app/policies/incident_policy.rb` | Permissions and scope |

### `Monitoring::Hooks.after_transition(transition, outcome)`

| Transition | Call |
|---|---|
| `transition.went_down?` (to `down`, from anything else) | `Incidents::OpenIncident.new(transition, outcome).call` |
| `transition.recovered?` (from `down` to `up`) | `Incidents::ResolveIncident.new(check_id: transition.check_id, at: transition.at, resolution: :recovered).call` |
| Anything else | Nothing |

### `Incidents::OpenIncident#call`

1. Load the check.
2. In a transaction: create the `Incident` with `account_id` from the check, `started_at = transition.first_failure_at || transition.at`,
   `cause_code`, `cause_message`, `status_code`, `details` from the outcome. Create the `opened` event with `occurred_at = transition.at`
   and `data: { cause_code: }`.
3. If the unique index raises `ActiveRecord::RecordNotUnique`, return the existing open incident. This makes the call safe to repeat.
4. After commit: `Incidents::BroadcastIncident.new(incident).call`.
5. Return the incident.

### `Incidents::ResolveIncident#call`

Input: `check_id:`, `at:`, `resolution:` (`:recovered` or `:paused`).

1. Find the open incident for the check with a row lock. None: return `nil` (safe to repeat).
2. Set `resolved_at = [at, incident.started_at].max`, `resolution`.
3. Create the `resolved` event with `data: { duration_seconds:, resolution: }`.
4. After commit: broadcast. Return the incident.

### Controller

- `index`: `scope = policy_scope(Incident).includes(:check).recent_first`, then filter by `status`, then `pagy(:offset, scope, limit: 25)`.
- `show`: `@incident = Current.account.incidents.includes(:check, :events).find(params[:id])`, then `authorize`.

### Policy

| Action | Allowed |
|---|---|
| `index?`, `show?` | `owner`, `admin`, `member` |
| `Scope#resolve` | `scope.where(account: context.account)` |

## Edge cases

| Case | Expected behavior |
|---|---|
| `went_down?` fires twice for one check | One incident. The second call returns the existing one |
| Recovery with no open incident (for example incident was resolved by pause) | Nothing happens |
| Check deleted with an ongoing incident | Database cascade removes incidents and events |
| `first_failure_at` missing on the transition | `started_at` uses `transition.at` |
| Clock skew makes `at` earlier than `started_at` | `resolved_at` is clamped to `started_at`. The check constraint holds |
| Incident open for 40 days | Duration label `40d 3h` |
| Another account's incident id | 404 |

## Security

- Account scoping and `IncidentPolicy`. 404 for other accounts.
- Error messages from targets are shown escaped (ERB default). Never `html_safe`.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/incident_spec.rb` | Validations, scopes (`overlapping` boundaries), `duration_seconds`, check constraint, unique open index |
| `spec/models/incident_event_spec.rb` | Validations, order |
| `spec/models/incidents/duration_label_spec.rb` | `0`, `45`, `60`, `3600`, `3660`, `90000`, large values |
| `spec/services/incidents/open_incident_spec.rb` | Creates incident and event with outcome data. Idempotent. Uses `first_failure_at` |
| `spec/services/incidents/resolve_incident_spec.rb` | Resolves with reason and event. No-op without open incident. Clamping |
| `spec/services/monitoring/hooks_spec.rb` | Calls the right service per transition, nothing otherwise |
| `spec/policies/incident_policy_spec.rb` | Roles and scope |
| `spec/components/incidents/*_spec.rb` | Badge and timeline render each kind |
| `spec/components/ui/tabs_component_spec.rb` | Active tab |
| `spec/requests/dashboard/incidents_spec.rb` | Index with each tab, pagination, show, other account 404, not logged in |
| `spec/system/incidents_spec.rb` | Stubbed target fails twice: incident appears in list. Then passes: shows Resolved without reload |

Factories: `incidents.rb` (trait `:resolved`), `incident_events.rb`.

## Done when

- [x] Every task below is complete.
- [x] In development, a down monitor creates an incident that resolves itself when the monitor is up again.
- [x] Incidents list and detail work, with tabs, pagination and live refresh.
- [x] The database rejects a second open incident for the same check.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. Migrations and models, with specs. Associations on `Check` and `Account`. Factories.
2. `Incidents::DurationLabel`, with spec.
3. `OpenIncident`, `ResolveIncident`, `BroadcastIncident`, with specs.
4. Fill `Monitoring::Hooks`, with spec.
5. `IncidentPolicy`, controller, routes, navigation item and icon, with request spec.
6. Components and views, copy, live refresh.
7. System spec.

## Open questions

None.

## Implementation notes

- **Resolution enum:** `Incident` uses `prefix: true` (`resolution_recovered?`, `resolution_paused?`), so `Incident.paused`
  does not read like a check status.
- **After commit:** `OpenIncident` and `ResolveIncident` broadcast through `ActiveRecord.after_all_transactions_commit`.
  It runs at once outside a transaction and waits for the commit inside one.
- **`OpenIncident` repeat:** the `RecordNotUnique` rescue sits outside the transaction, then returns the existing open incident.
- **`ResolveIncident`** raises `ArgumentError` for a resolution other than `recovered` or `paused`.
- **`Incidents::TimelineComponent`** takes `incident:`, not only the events, so the "opened" line can show "HTTP 503"
  from the incident's `status_code`. Each kind has a public `<kind>_line(data)` method.
- **Page badge:** `Ui::PageHeaderComponent` has a `badge` slot. The dashboard layout fills it from `content_for(:page_badge)`.
- **`IncidentsHelper`** holds `incident_cause_label` and `incident_duration_label`, shared by list and detail.
- **Time format:** `time.formats.incident` (`%b %-d, %Y %H:%M`) in `incidents.en.yml`. Pages use the user's timezone
  from `Dashboard::BaseController`.
- **Live refresh:** `turbo_refreshes_with` is called in each view, and it fills `content_for :head` itself.
  In tests Turbo debounces refreshes with `ImmediateDebouncer`.
- **Icons:** `shield-exclamation` (24 outline, like the other icons).
- **Specs:** model specs need `type: :model` for shoulda one-liners. The sidebar spec now uses `:status_pages` as the key
  that matches no item.
- **Manual run:** a local target went down, an incident opened with the "opened" event, and it resolved as `recovered`
  when the target came back. List and detail were checked on a dev server as the demo user.
