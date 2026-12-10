# 025: Monitor groups and tags

| | |
|---|---|
| **Status** | Done |
| **Phase** | 5 |
| **Depends on** | 024 |
| **Domain** | Monitoring |

## Goal

Users organize many monitors in two ways:

- **Groups**: each monitor can be in one group, like a folder ("Production API", "Marketing sites"). Groups shape the list, status pages and SLA policies.
- **Tags**: many free labels per monitor ("eu", "critical"), used for filtering and bulk actions.

## Out of scope

- Nested groups. Not in v1.
- Permissions per group. Not in v1.
- Alert storm per group. Later.

## User flow

1. On the monitor form, "Group" select (with "No group" and "New group..." that opens a small modal) and "Tags" input (type, comma or Enter to add, suggestions from existing tags).
2. On `/monitors`, a "Group by" switch shows the list in sections: group header with name, count and a status summary (3 up, 1 down), collapsible. "No group" section last.
3. Filters gain "Group" and "Tag" selects. Bulk bar gains "Move to group" and "Add tag".
4. `/monitors/groups`: rename, reorder, delete groups (monitors become ungrouped). `/monitors/tags`: rename, recolor, delete tags.
5. Status page settings: toggle "Show monitor groups". The public page then shows services in sections by group.

## Pages and UI

### Routes

Inside the dashboard scope, before `resources :checks`:

```ruby
namespace :checks, path: "monitors" do
  resources :groups, only: %i[index create update destroy]
  resources :tags, only: %i[index update destroy]
  resource :bulk_grouping, only: :create
  resource :bulk_tagging, only: :create
end
```

| Method | Path | Controller#action |
|---|---|---|
| GET | `/monitors/groups` | `Dashboard::Checks::GroupsController#index` |
| POST | `/monitors/groups` | `#create` (also used by the form modal, responds with a Turbo Stream that adds the option) |
| PATCH | `/monitors/groups/:id` | `#update` (name, position) |
| DELETE | `/monitors/groups/:id` | `#destroy` |
| GET | `/monitors/tags` | `Dashboard::Checks::TagsController#index` |
| PATCH | `/monitors/tags/:id` | `#update` (name, color) |
| DELETE | `/monitors/tags/:id` | `#destroy` |
| POST | `/monitors/bulk_grouping` | `Dashboard::Checks::BulkGroupingsController#create` (`check_ids[]`, `check_group_id` or blank for none) |
| POST | `/monitors/bulk_tagging` | `Dashboard::Checks::BulkTaggingsController#create` (`check_ids[]`, `tag_name`) |

The list's `group_by=group` and `group_id`, `tag_id` filters are params on `/monitors`.

### Tag input

Stimulus `checks--tag-input`: chips with remove buttons, a text input, suggestions from a `<datalist>` of existing tag names. Submits as `check[tag_names]` (a comma-separated string). Max 10 tags per monitor.

### Tag colors

Fixed palette names (`gray`, `red`, `amber`, `green`, `blue`, `indigo`, `pink`) mapped to token-based classes in `Ui::BadgeComponent` (extend it with these tones). New tags get a color from the name's hash, so the same name looks the same everywhere.

### Grouped list

- `Checks::GroupedListComponent` renders sections. Status summary per group from the rows already loaded (no extra queries).
- Pagination: when grouped, show up to 500 monitors on one page without pagination (sections need whole groups). Over 500, grouped view is disabled with a note "Too many monitors to group. Use filters."

### Status page groups

- `status_pages.show_groups` boolean (default false).
- Public view: sections in group position order, services ordered by their page position within each section; ungrouped ones in a final section without a title.

## Data

### Tables

`check_groups`: `account_id` (FK cascade), `name` (max 100), `position` integer default 0, timestamps. Unique index (`account_id`, `lower(name)`).

`tags`: `account_id` (FK cascade), `name` (max 30, lowercase, `a-z0-9-_ .`), `color` string, timestamps. Unique (`account_id`, `name`).

`taggings`: `tag_id` (FK cascade), `check_id` (FK cascade, indexed), `created_at`. Unique (`tag_id`, `check_id`).

Migrations on existing tables:

- `AddCheckGroupToChecks`: `add_reference :checks, :check_group, index: { algorithm: :concurrently }, foreign_key: { on_delete: :nullify, validate: false }` with `disable_ddl_transaction!`, then `ValidateCheckGroupForeignKey`.
- `AddShowGroupsToStatusPages`: boolean `null: false, default: false`.

### Models

- `CheckGroup`: `has_many :checks, dependent: :nullify` (the FK also nullifies). Validations.
- `Tag`, `Tagging`. `Check`: `belongs_to :check_group, optional: true`, `has_many :taggings, dependent: :delete_all`, `has_many :tags, through: :taggings`.
- `Check#tag_names=(string)`: split on commas, normalize, find or create tags in the account, max 10. `tag_names` returns the joined string.
- Validation: `check_group` must belong to the same account.

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Checks::FilterQuery` | (spec 009) | Adds `group_id` (`none` for ungrouped) and `tag_id` |
| `Checks::AssignTags` | `app/services/checks/assign_tags.rb` | Used by `tag_names=` and bulk tagging. One `insert_all` for taggings |
| `Checks::GroupedListComponent` | `app/components/checks/grouped_list_component.rb` | Sections |
| Bulk controllers | under `app/controllers/dashboard/checks/` | Reuse `BulkSelection` concern from spec 009 |

`Dashboard::ChecksController` permits `check_group_id` and `tag_names`. Index preloads `tags` and `check_group` (no N+1, Bullet raises).

## Edge cases

| Case | Expected behavior |
|---|---|
| Group deleted | Its monitors become ungrouped. Status pages fall back to the ungrouped section |
| Tag "Critical " and "critical" | Same tag |
| 11 tags | Validation error |
| Tag renamed to an existing name | Error "already exists" |
| Group of another account in params | Rejected |
| Grouped view with 600 monitors | Disabled with the note |

## Security

- All ids scoped to the account. Tag names restricted to a safe character set.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/check_group_spec.rb`, `tag_spec.rb`, `tagging_spec.rb` | Validations, uniqueness, nullify |
| `spec/models/check_spec.rb` | Extend: `tag_names=`, limit, same-account group |
| `spec/queries/checks/filter_query_spec.rb` | Extend: group and tag filters, `none` |
| `spec/components/checks/grouped_list_component_spec.rb` | Sections, summary counts, ungrouped last |
| `spec/requests/dashboard/checks/groups_spec.rb`, `tags_spec.rb`, `bulk_groupings_spec.rb`, `bulk_taggings_spec.rb` | Actions, scoping, 404 |
| `spec/models/status_pages/public_view_spec.rb` | Extend: sections when `show_groups` |
| `spec/system/groups_and_tags_spec.rb` | Create group from the form modal, add tags, group the list, filter by tag |

## Done when

- [x] Every task below is complete.
- [x] Monitors can be grouped and tagged, listed by group, filtered and bulk edited.
- [x] Status pages can show groups.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. Migrations (FK in two steps), models, with specs.
2. `AssignTags`, `tag_names=`, form fields, tag input controller, group modal. Specs.
3. Filters, grouped list component, list switch. Specs.
4. Groups and tags management pages. Bulk grouping and tagging. Specs.
5. Status page groups. Specs.
6. System spec.

## Open questions

None.

## Implementation notes

- Migrations `20261210200614` to `200619`. The `checks.check_group_id` foreign key is added unvalidated with a
  concurrent index (`200617`), then validated (`200618`).
- Tag colors are tokens in `@theme` (`--color-tag-*`), used by the new `Ui::BadgeComponent` tones.
- Tag handling lives in the `Check::GroupsAndTags` concern; `Checks::AssignTags` writes taggings with one `insert_all`.
  Bulk tagging skips monitors that would go over 10 tags, and the notice says how many got the tag.
- The grouped list is one table with a header row per group (`Checks::GroupedListComponent`), so row selection and
  live row updates work as before. `checks--group-toggle` folds a section.
- The Group filter, Tag filter and the "Grouped" switch show only when the account has groups or tags.
- The monitors list, groups and tags pages share tabs (`dashboard/checks/_management_tabs`).
- "New group..." in the monitor form opens a modal; its Turbo Stream replaces the select with the new group chosen.
- Status page groups: `StatusPages::PublicView#sections` (one extra query, only with `show_groups`).
