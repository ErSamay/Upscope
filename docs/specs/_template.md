# NNN: Spec title

| | |
|---|---|
| **Status** | Draft |
| **Phase** | N |
| **Depends on** | NNN, NNN |
| **Domain** | Accounts / Monitoring / Incidents / Alerting / StatusPages / Maintenance |

## Goal

What the user can do when this spec is done. Two or three sentences.

## Out of scope

What this spec does **not** build, and which spec builds it.

- Thing one. Built in spec NNN.

## User flow

The steps a user takes, in order. One flow per main action.

1. User clicks ...
2. System shows ...

## Pages and UI

### Routes

| Method | Path | Controller#action | Page or result |
|---|---|---|---|
| GET | `/checks` | `Dashboard::ChecksController#index` | Checks list |

### Screens

For each screen: layout, fields, buttons, empty state, loading state, error state.
Reference the UI from `docs/research/` when it helps.

### Components

| Component | File | Used for |
|---|---|---|
| `Ui::ExampleComponent` | `app/components/ui/example_component.rb` | ... |

### Copy

Exact UI text that matters: page titles, button labels, empty states, error messages.
All text goes in `config/locales/en/<area>.en.yml`.

## Data

### Tables

`table_name`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `account_id` | bigint | no | | FK, indexed |

Indexes:

- `index_table_on_x` on (`x`)

### Migrations

List migrations in order. Note anything `strong_migrations` cares about.

### Models

| Model | File | Associations | Validations | Scopes |
|---|---|---|---|---|

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Domain::DoThing` | `app/services/domain/do_thing.rb` | One sentence |

For important classes, describe the logic step by step, with inputs and outputs.

### Jobs

| Job | Queue | Trigger | Retries |
|---|---|---|---|

### Policies

| Policy | Action | Who is allowed |
|---|---|---|

## Edge cases

| Case | Expected behavior |
|---|---|

## Security

Tenant isolation, input validation, secrets, rate limits. Write "None new" if none.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/x_spec.rb` | Validations and scopes |
| `spec/requests/dashboard/x_spec.rb` | Every action, including another account's record returns 404 |
| `spec/system/x_spec.rb` | The main user flow end to end |

## Done when

- [ ] Every task below is complete.
- [ ] Every route in "Routes" works as described.
- [ ] All tests listed above exist and pass.
- [ ] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.
- [ ] Spec-specific outcome one.

## Tasks

Do these in order. Each task leaves the app working and the tests green.

1. Migration and model, with model spec.
2. Service, with service spec.
3. Controller, routes and views, with request spec.
4. System spec for the main flow.

## Open questions

Must be empty before the status becomes `Ready`.

## Implementation notes

Filled in while building. Anything that differed from this spec, and why.
