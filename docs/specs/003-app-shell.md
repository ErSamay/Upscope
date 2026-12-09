# 003: App shell, sidebar, account menu, tenancy

| | |
|---|---|
| **Status** | Done |
| **Phase** | 0 |
| **Depends on** | 002 |
| **Domain** | Accounts, shared UI |

## Goal

A logged-in user sees the real Upscope app frame: a sidebar on the left, a page header,
and an empty dashboard. Every later dashboard page plugs into this frame.
Behind it, every request knows the current user and account, uses the user's timezone,
and runs permission checks with Pundit.

## Out of scope

- Any sidebar item except "Dashboard". Each later spec adds its own item (see Navigation).
- Dashboard numbers and cards. Spec 010.
- Account settings pages. Spec 027. The menu item is added there.
- Upgrade button and plan badge. Spec 031.
- Switching between accounts. Not in v1. Data already allows many accounts per user.
- Collapsing the sidebar on desktop. Not in v1.

## User flow

1. User logs in and lands on `/`.
2. Sees the sidebar: wordmark, "Dashboard" (active), and the account block at the bottom.
3. Sees the header "Dashboard" and an empty state.
4. Clicks the `⋯` button in the account block. A menu opens with their email and "Log out".
5. Clicks "Log out". Lands on `/login`.
6. On a phone width, the sidebar is hidden. A menu button in the top bar opens it as a drawer.

## Pages and UI

### Routes

`config/routes/dashboard.rb` keeps the `authenticated` and `unauthenticated` root blocks from spec 002.
No new routes.

| Method | Path | Controller#action | Page or result |
|---|---|---|---|
| GET | `/` | `Dashboard::HomesController#show` | Dashboard (now in the app shell) |

### Layout

`app/views/layouts/dashboard.html.erb`. Desktop (`lg` and up):

```
+---------------------+------------------------------------------------+
| Upscope             |  Page title                 [page actions]     |
|                     |------------------------------------------------|
| > Dashboard         |                                                |
|                     |  flash                                         |
|                     |                                                |
|                     |  page content                                  |
|                     |                                                |
|                     |                                                |
| (SJ) Samay Jain  ⋯  |                                                |
+---------------------+------------------------------------------------+
```

| Area | Rule |
|---|---|
| Sidebar | Fixed, width 256px, full height, `bg-surface`, right border `border-line` |
| Wordmark | "Upscope" with a green dot, links to `/` |
| Nav | Vertical list from `Dashboard::Navigation` (below). Active item: `bg-surface-raised`, `text-fg`, primary left bar. Others: `text-fg-muted` |
| Account block | Bottom of the sidebar: initials avatar, name (truncated), `⋯` dropdown |
| Main | Left padding 256px on desktop. Max content width 1280px, padding 32px |
| Header | `content_for(:page_title)` as `<h1>`, `content_for(:page_actions)` on the right |
| Flash | `Ui::FlashComponent` under the header |

Mobile (below `lg`):

- Sidebar hidden. A top bar shows the menu button (`bars-3` icon) and the wordmark.
- The menu button opens the sidebar as a drawer over the page, with a dark backdrop.
- The drawer closes on backdrop click, Esc, the close button, and after a nav link click.

### Navigation

`app/models/dashboard/navigation.rb`, a plain Ruby class (not Active Record):

```ruby
module Dashboard
  class Navigation
    Item = Data.define(:key, :label_key, :icon, :path_helper)

    ITEMS = [
      Item.new(key: :dashboard, label_key: "dashboard.nav.dashboard", icon: "home", path_helper: :authenticated_root_path)
      # Later specs add items here, one line each, in this order:
      # monitors (004), incidents (006), status_pages (021), maintenance (024),
      # team (026), integrations (017)
    ].freeze
  end
end
```

- A view knows which item is active through `content_for(:nav_key, :dashboard)` set by each page.
  No guessing from the URL.
- The final order, for later specs: Dashboard, Monitors, Incidents, Status pages, Maintenance, Team, Integrations & API.

### Components

| Component | File | Used for |
|---|---|---|
| `Dashboard::SidebarComponent` | `app/components/dashboard/sidebar_component.rb` | Wordmark, nav items, account block. Arguments: `items:`, `active_key:`, `user:` |
| `Dashboard::NavItemComponent` | `app/components/dashboard/nav_item_component.rb` | One link with icon and label, active or not |
| `Dashboard::AccountMenuComponent` | `app/components/dashboard/account_menu_component.rb` | Initials avatar, name, `Ui::DropdownComponent` with email (muted, not a link) and "Log out" (`tone: :danger`, `method: :delete`, to `destroy_user_session_path`) |
| `Ui::AvatarComponent` | `app/components/ui/avatar_component.rb` | Initials in a circle. Up to 2 letters from the name. Arguments: `name:`, `size: :md` |
| `Ui::PageHeaderComponent` | `app/components/ui/page_header_component.rb` | Title and an `actions` slot. Used by the layout |

Stimulus: `ui--drawer` in `app/javascript/controllers/ui/drawer_controller.js` for the mobile sidebar.

Icons to copy (same rule as spec 001): `home`.

### Dashboard page

`app/views/dashboard/homes/show.html.erb` replaces the spec 002 placeholder:

- `content_for :title, t(".title")`, `content_for :page_title, t(".title")`, `content_for :nav_key, :dashboard`.
- One `Ui::EmptyStateComponent` with icon `home`.

### Copy

`config/locales/en/dashboard.en.yml`:

| Key | Text |
|---|---|
| `dashboard.nav.dashboard` | Dashboard |
| `dashboard.homes.show.title` | Dashboard |
| `dashboard.homes.show.empty_title` | Welcome to Upscope, %{name} |
| `dashboard.homes.show.empty_body` | Your monitors and their status will show here. |
| `dashboard.account_menu.open` | Open account menu |
| `dashboard.account_menu.log_out` | Log out |
| `dashboard.drawer.open` | Open menu |
| `dashboard.drawer.close` | Close menu |
| `dashboard.errors.forbidden` | You do not have access to that. |
| `dashboard.errors.no_account` | Your user is not part of any workspace. Please contact support. |

## Data

No new tables.

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Current` | `app/models/current.rb` | `ActiveSupport::CurrentAttributes` with `user`, `account`, `membership` |
| `Dashboard::BaseController` | `app/controllers/dashboard/base_controller.rb` | Parent of every dashboard controller. Login, `Current`, timezone, Pundit, layout |
| `Dashboard::HomesController` | `app/controllers/dashboard/homes_controller.rb` | Now inherits `Dashboard::BaseController` |
| `ApplicationPolicy` | `app/policies/application_policy.rb` | Pundit base policy. Denies everything by default |
| `HomePolicy` | `app/policies/home_policy.rb` | `show?` true for any member except `notify_only` |
| `UserContext` | `app/policies/user_context.rb` | `Data.define(:user, :account, :membership)`. What Pundit passes to policies |

### `Dashboard::BaseController`

```ruby
module Dashboard
  class BaseController < ApplicationController
    include Pundit::Authorization

    layout "dashboard"

    before_action :authenticate_user!
    before_action :set_current_account
    around_action :use_user_time_zone

    after_action :verify_authorized, except: :index
    after_action :verify_policy_scoped, only: :index

    rescue_from Pundit::NotAuthorizedError, with: :forbidden
  end
end
```

Private methods (each under 15 lines):

| Method | Does |
|---|---|
| `set_current_account` | `Current.user = current_user`. `Current.membership = current_user.memberships.includes(:account).order(:created_at).first`. If nil: sign out, redirect to `/login` with `dashboard.errors.no_account`. Else `Current.account = Current.membership.account` |
| `use_user_time_zone` | `Time.use_zone(Current.user.timezone) { yield }` |
| `pundit_user` | `UserContext.new(user: Current.user, account: Current.account, membership: Current.membership)` |
| `forbidden` | `redirect_back_or_to authenticated_root_path` with alert `dashboard.errors.forbidden`, status `:see_other` |

Rules for every later dashboard controller:

- Inherit `Dashboard::BaseController`.
- Load records through `Current.account` (spec 000 §5). Another account's record raises
  `ActiveRecord::RecordNotFound`, which Rails turns into 404.
- Call `authorize` in every non-index action and `policy_scope` in `index`.

### `ApplicationPolicy`

- `initialize(context, record)`: stores `context` (a `UserContext`) and `record`.
- Helper methods: `owner?`, `admin_or_owner?`, `can_log_in?` (role is not `notify_only`).
- Every action method returns `false` by default.
- `Scope#resolve` raises `NotImplementedError`, so every resource must define its own scope.

### Notify-only users

`notify_only` members cannot log in (spec 000 §5). Add to `User`:
`active_for_authentication?` returns `false` when the user has at least one membership and every membership is `notify_only`.
A user with no membership at all can log in, and is then handled by `set_current_account`.
Set `inactive_message` to `:notify_only` with copy "This user only receives alerts and cannot log in."
(key `devise.failure.user.notify_only` in `config/locales/en/auth.en.yml`).

### Gems

| Gem | Group | Note |
|---|---|---|
| `pundit` | default | Latest 2.x. Do not run its generator; write `ApplicationPolicy` by hand as above |

## Edge cases

| Case | Expected behavior |
|---|---|
| User with no membership | Signed out, sent to `/login` with the "no workspace" message |
| User with two memberships | The oldest one is used. Switching comes later |
| User timezone `"Asia/Kolkata"` | Times in views show IST. A spec proves `Time.zone.name` inside the action |
| Controller forgets `authorize` | `Pundit::AuthorizationNotPerformedError` in tests, so the bug is caught early |
| Long user name | Truncated with an ellipsis in the account block. Full name in a `title` attribute |
| JavaScript off | Desktop sidebar works. Mobile drawer does not open; acceptable |

## Security

- Every dashboard page requires login (`authenticate_user!` in the base controller).
- Pundit is on by default. A missing `authorize` fails loudly in tests.
- `Current` is reset by Rails after each request. Jobs never read it (spec 000 §5).
- Notify-only users cannot log in.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/current_spec.rb` | Attributes exist and reset |
| `spec/models/dashboard/navigation_spec.rb` | Every item's `path_helper` is a real route helper. Every `label_key` exists in the locale file. Every `icon` file exists |
| `spec/policies/application_policy_spec.rb` | Denies everything by default. Scope raises |
| `spec/policies/home_policy_spec.rb` | Owner, admin, member allowed. Notify-only denied |
| `spec/components/dashboard/sidebar_component_spec.rb` | Renders items, marks the active one, renders account block |
| `spec/components/dashboard/account_menu_component_spec.rb` | Initials, name, email, log out button with DELETE |
| `spec/components/ui/avatar_component_spec.rb` | Initials for "Samay Jain" is "SJ", for "samay" is "S", for blank is "?" |
| `spec/components/ui/page_header_component_spec.rb` | Title and actions slot |
| `spec/requests/dashboard/homes_spec.rb` | Extend spec 002's file: logged in shows the shell and empty state. User without membership is signed out. Time zone is the user's |
| `spec/requests/users/sessions_spec.rb` | Extend: notify-only user cannot log in and sees the message |
| `spec/system/app_shell_spec.rb` | Log in, see sidebar and empty state, open account menu, log out. At 390px width: open and close the drawer |

## Done when

- [x] Every task below is complete.
- [x] Logged-in pages render inside the sidebar layout on desktop and the drawer layout on mobile.
- [x] `Current.user`, `Current.account` and `Current.membership` are set on every dashboard request.
- [x] Pundit verification is on in `Dashboard::BaseController`.
- [x] Notify-only users cannot log in.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.
- [x] `docs/architecture.md` "Later" section no longer lists `pundit` as pending.

## Tasks

1. Add `pundit`. Write `UserContext`, `ApplicationPolicy`, `HomePolicy`, with specs.
2. Write `Current` and `Dashboard::BaseController`. Move `Dashboard::HomesController` onto it. Request specs.
3. Notify-only login block on `User`, with request spec.
4. `Ui::AvatarComponent`, `Ui::PageHeaderComponent`, with specs.
5. `Dashboard::Navigation`, `NavItemComponent`, `SidebarComponent`, `AccountMenuComponent`, with specs. Copy the `home` icon.
6. Dashboard layout and the `ui--drawer` controller.
7. New dashboard home view and copy.
8. System spec.
9. Update `docs/architecture.md` "Later" section.

## Open questions

None.

## Implementation notes

- `pundit` 2.5.2. `ApplicationPolicy` was written by hand, no generator.
- `HomesController#show` calls `authorize :home, :show?`, so Pundit finds `HomePolicy` from the symbol.
- `Ui::DropdownComponent` gained a `header` slot (the email in the account menu, muted and not a link)
  and a `side:` option (`:bottom` default, `:top` for the account menu at the bottom of the sidebar).
- `Ui::FlashComponent` gained `inline:`. The dashboard layout uses `inline: true` so the flash sits under the header.
  The auth layout keeps the floating default.
- The sidebar renders twice in the dashboard layout: once fixed on desktop, once inside the mobile drawer.
- The `ui--drawer` controller closes on Esc through `keydown.esc@window`.
- `Dashboard::BaseController` uses `after_action :verify_authorized, unless: -> { action_name == "index" }` and
  `verify_policy_scoped, if: -> { action_name == "index" }` instead of `except: :index` and `only: :index`.
  With `raise_on_missing_callback_actions` (on in development and test), `only: :index` raises in any controller
  without an `index` action, which made the dashboard return 404.
- The placeholder copy from spec 002 (`dashboard.homes.show.logged_in_as`, `log_out`) was removed from
  `auth.en.yml`. The spec 002 system spec now logs out through the account menu.
