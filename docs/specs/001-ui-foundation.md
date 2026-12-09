# 001: UI foundation

| | |
|---|---|
| **Status** | Done |
| **Phase** | 0 |
| **Depends on** | 000 |
| **Domain** | Shared UI |

## Goal

Every later spec builds pages from the same small set of components and design tokens.
After this spec, the app has a dark theme, base UI components, a form builder, icons,
a development-only UI gallery page, and a working test setup for components and browsers.

## Out of scope

- Login and auth layout. Spec 002.
- Sidebar and logged-in layout. Spec 003.
- Light theme. Not in v1.
- Charts. Spec 008.
- Any domain component (for example the uptime bar). Built by the spec that needs it.

## User flow

There is no end-user flow. The developer flow is:

1. Run `bin/dev`.
2. Open `http://localhost:3000/dev/ui`.
3. See every component in every variant on one dark page.

## Pages and UI

### Routes

| Method | Path | Controller#action | Page or result |
|---|---|---|---|
| GET | `/dev/ui` | `Dev::UiGalleriesController#show` | UI gallery. **Development and test only** |

Add a new routes file `config/routes/dev.rb`, drawn from `config/routes.rb` with `draw :dev`.
Wrap its content in `if Rails.env.local?` (true in development and test only).

### Design tokens

Defined once in `app/assets/stylesheets/application.tailwind.css` with Tailwind v4 `@theme`.
Components use only these names, never raw hex values.

| Token | Value | Tailwind utilities | Used for |
|---|---|---|---|
| `--color-canvas` | `#0f141c` | `bg-canvas` | Page background |
| `--color-surface` | `#161d29` | `bg-surface` | Cards, sidebar |
| `--color-surface-raised` | `#1d2533` | `bg-surface-raised` | Inputs, hover rows, menus |
| `--color-line` | `#273142` | `border-line` | Borders, dividers |
| `--color-fg` | `#e6eaf2` | `text-fg` | Main text |
| `--color-fg-muted` | `#8a94a7` | `text-fg-muted` | Hints, secondary text |
| `--color-primary` | `#5b5bf0` | `bg-primary` | Primary buttons, focus rings, active nav |
| `--color-primary-hover` | `#4a4ae0` | `bg-primary-hover` | Primary button hover |
| `--color-up` | `#22c55e` | `text-up`, `bg-up` | Up, success |
| `--color-down` | `#ef4444` | `text-down`, `bg-down` | Down, danger |
| `--color-warn` | `#f59e0b` | `text-warn`, `bg-warn` | Verifying, warnings |
| `--color-info` | `#3b82f6` | `text-info`, `bg-info` | Maintenance, info |
| `--color-idle` | `#6b7280` | `text-idle`, `bg-idle` | Paused, pending |

Other rules:

- Font: system stack (`ui-sans-serif, system-ui, ...`). No web font download.
- Radius: `rounded-lg` for cards and inputs, `rounded-md` for buttons and badges.
- Focus: every interactive element shows `focus-visible:ring-2 ring-primary`.
- `<html>` gets `class="h-full bg-canvas text-fg antialiased"` and `color-scheme: dark`.
- Class names in Ruby are full literal strings. Never build a class name by string
  interpolation, because Tailwind cannot see it.

### Base layout

Update `app/views/layouts/application.html.erb`:

- Title default: `content_for(:title)` then `" · Upscope"`, or just `Upscope`.
- `application-name` meta: `Upscope`.
- Body renders `Ui::FlashComponent` for `flash`, then `yield`.

### Components

All under `app/components/ui/`. Each is a `ViewComponent::Base` subclass with an ERB template
next to it, unless the markup fits in a `call` method of under 15 lines.

| Component | Arguments | Variants and behavior |
|---|---|---|
| `Ui::ButtonComponent` | `label:`, `variant: :primary`, `size: :md`, `href: nil`, `type: :button`, `icon: nil`, `disabled: false`, `**html` | Variants: `primary`, `secondary`, `danger`, `ghost`. Sizes: `sm`, `md`. Renders `<a>` when `href` is given, else `<button>`. Extra `html` options pass through (for `data:` attributes) |
| `Ui::IconComponent` | `name:`, `size: 20`, `class_name: nil` | Inlines an SVG from `app/assets/images/icons/<name>.svg`. Raises `ArgumentError` for an unknown name. Caches file reads in a class-level hash. Adds `aria-hidden="true"` |
| `Ui::CardComponent` | `title: nil`, `padded: true` | Slots: `header_actions`, `footer`. Title renders as `<h2>` |
| `Ui::BadgeComponent` | `label:`, `tone: :neutral` | Tones: `neutral`, `up`, `down`, `warn`, `info`, `primary` |
| `Ui::StatusDotComponent` | `status:`, `pulse: false` | Statuses from spec 000 §7.1: `pending`, `up`, `verifying`, `down`, `paused`, `maintenance`. Includes a visually hidden label for screen readers |
| `Ui::FlashComponent` | `flash:` | Renders `notice` as success and `alert` as error. Each message has a close button (Stimulus `ui--dismiss`). Renders nothing when empty |
| `Ui::EmptyStateComponent` | `title:`, `body: nil`, `icon: nil` | Slot: `actions`. Centered in a card |
| `Ui::ModalComponent` | `id:`, `title:` | Native `<dialog>`. Slots: `body`, `footer`. Opened by any element with `data-action="ui--modal#open"` and `data-ui--modal-id-param`. Closes on Esc, on the close button and on backdrop click |
| `Ui::DropdownComponent` | `align: :right` | Slots: `trigger`, `items` (many). Opens on click, closes on outside click and Esc. Arrow keys move focus between items |
| `Ui::DropdownItemComponent` | `label:`, `href: nil`, `method: nil`, `tone: :default`, `icon: nil` | `tone: :danger` renders red text. `method: :delete` renders `button_to` |

### Stimulus controllers

Under `app/javascript/controllers/ui/`. Each one under 100 lines.

| Identifier | File | Does |
|---|---|---|
| `ui--dismiss` | `dismiss_controller.js` | Removes its element on click |
| `ui--modal` | `modal_controller.js` | Opens and closes a `<dialog>` by id |
| `ui--dropdown` | `dropdown_controller.js` | Toggle, outside click, Esc, arrow keys |

Check that `pin_all_from "app/javascript/controllers", under: "controllers"` registers
nested folders with the `ui--` prefix. If not, register them in `controllers/index.js`.
Delete nothing: leave `hello_controller.js` for the user to remove.

### Form builder

`app/form_builders/ui_form_builder.rb`, class `UiFormBuilder < ActionView::Helpers::FormBuilder`.
Set it as the default: `ActionView::Base.default_form_builder = UiFormBuilder` in
`config/initializers/form_builder.rb`.

| Method | Renders |
|---|---|
| `text_field`, `email_field`, `password_field`, `url_field`, `number_field`, `text_area` | Label, input, optional `hint:`, and the first error message for the field |
| `select` | Same wrapper around a styled native `<select>` |
| `toggle(attribute, label:, hint: nil)` | A switch built on a checkbox (`role="switch"`) |
| `check_box` | Checkbox with label on the right |
| `submit(label = nil, variant: :primary)` | Uses `Ui::ButtonComponent` styles |

Rules:

- Pass `wrapper: false` to get the plain Rails field without label and error.
- A field with errors gets a red border and `aria-invalid="true"`, and its error text has an id
  referenced by `aria-describedby`.
- Labels come from `human_attribute_name`. No hard-coded text.
- Turn off Rails' default `field_with_errors` wrapper:
  `config.action_view.field_error_proc = ->(html, _) { html }` in the same initializer.

### Icons

- Source: the `heroicons` npm package, version 2.2.0, MIT license, folder `24/outline/`.
- Copy these files into `app/assets/images/icons/`: `check-circle`, `x-circle`,
  `exclamation-triangle`, `information-circle`, `x-mark`, `chevron-down`, `ellipsis-horizontal`,
  `bars-3`, `plus`.
- Copy the package `LICENSE` file to `app/assets/images/icons/LICENSE`.
- Do not add `heroicons` to `package.json`. Copy the files once. Later specs copy more icons the same way.
- Keep `stroke="currentColor"` in each file, so icons take the text color.

### UI gallery

- `Dev::UiGalleriesController < ApplicationController`, action `show`.
- First line: `raise ActionController::RoutingError, "Not Found" unless Rails.env.local?`.
  The route has the same guard. Both guards stay.
- View `app/views/dev/ui_galleries/show.html.erb` shows each component in every variant,
  one card per component, plus a sample form built with `UiFormBuilder` on a
  `Dev::SampleForm` (an `ActiveModel::Model` with `name`, `email`, `notify` and one forced error).
- `Dev::SampleForm` lives in `app/models/dev/sample_form.rb`.

### Copy

| Key | Text |
|---|---|
| `ui.flash.close` | Close |
| `ui.modal.close` | Close |
| `ui.status.pending` | Not checked yet |
| `ui.status.up` | Up |
| `ui.status.verifying` | Verifying |
| `ui.status.down` | Down |
| `ui.status.paused` | Paused |
| `ui.status.maintenance` | Maintenance |

File: `config/locales/en/ui.en.yml`.

## Data

None.

## Backend

### Gems

Add to the `Gemfile` and run `bundle install`:

| Gem | Group | Note |
|---|---|---|
| `view_component` | default | Latest 4.x. Check the install guide of the installed version |
| `capybara` | test | Latest 3.x |
| `cuprite` | test | Headless Chrome driver. Needs Chrome or Chromium on the machine |

### Test setup

| File | Change |
|---|---|
| `spec/rails_helper.rb` | Require `view_component/test_helpers` and `capybara/rspec`. Include `ViewComponent::TestHelpers` and `Capybara::RSpecMatchers` for `type: :component` |
| `spec/support/capybara.rb` | Register `:cuprite` with `window_size: [1400, 900]`, `process_timeout: 15`, `headless: !ENV["HEADFUL"]` |
| `spec/support/system.rb` | `config.before(:each, type: :system) { driven_by :cuprite }` |
| `spec/rails_helper.rb` | Load `spec/support/**/*.rb` (uncomment the existing line if present) |

## Edge cases

| Case | Expected behavior |
|---|---|
| Unknown icon name | `ArgumentError` with the name, so the mistake shows in development and tests |
| `ButtonComponent` with `href` and `disabled` | Renders `<a>` with `aria-disabled="true"`, no `href`, and muted styles |
| Flash with HTML in the message | Escaped, never rendered as HTML |
| Modal opened twice | Opening an open dialog does nothing |
| Dropdown with no items | Trigger still renders, menu does not open |
| `/dev/ui` in production | 404 (no route) |
| Gallery needs a flash to show | The gallery sets `flash.now[:notice]` and `flash.now[:alert]` sample messages |

## Security

- Icons are trusted repo files. Never pass a user value as an icon name.
- The gallery exists only in development and test, by route and by controller guard.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/components/ui/button_component_spec.rb` | Each variant and size, link vs button, disabled link |
| `spec/components/ui/icon_component_spec.rb` | Inlines SVG with `aria-hidden`, unknown name raises |
| `spec/components/ui/card_component_spec.rb` | Title, header actions and footer slots |
| `spec/components/ui/badge_component_spec.rb` | Each tone |
| `spec/components/ui/status_dot_component_spec.rb` | Each status, screen reader label |
| `spec/components/ui/flash_component_spec.rb` | Notice, alert, empty, HTML escaped |
| `spec/components/ui/empty_state_component_spec.rb` | Title, body, actions slot |
| `spec/components/ui/modal_component_spec.rb` | Dialog markup, title, slots |
| `spec/components/ui/dropdown_component_spec.rb` | Trigger, items, danger item, delete item uses a form |
| `spec/form_builders/ui_form_builder_spec.rb` | Label, hint, error text, `aria-invalid`, `wrapper: false`, toggle |
| `spec/requests/dev/ui_galleries_spec.rb` | Returns 200 and lists every component name |
| `spec/system/ui_foundation_spec.rb` | On `/dev/ui`: a modal opens and closes with Esc, a dropdown opens and closes on outside click, a flash message closes on click |

## Done when

- [x] Every task below is complete.
- [x] `/dev/ui` shows every component and variant on the dark theme in development.
- [x] No raw hex color appears in any component or view. Only token utilities.
- [x] Every component has a component spec, and all pass.
- [x] One system spec runs in headless Chrome and passes.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.
- [x] `docs/architecture.md` "Later" section no longer lists `view_component` as pending.

## Tasks

1. Add `view_component`, `capybara`, `cuprite`. Set up `spec/support`. Prove it with one trivial component spec.
2. Add design tokens and update the base layout.
3. Copy icons and the license. Build `Ui::IconComponent` with spec.
4. Build `ButtonComponent`, `BadgeComponent`, `StatusDotComponent`, `CardComponent`, `EmptyStateComponent` with specs.
5. Build `FlashComponent` and `ui--dismiss`, with spec.
6. Build `ModalComponent` with `ui--modal`, and `DropdownComponent`, `DropdownItemComponent` with `ui--dropdown`, with specs.
7. Build `UiFormBuilder` and its initializer, with spec.
8. Build the UI gallery, `Dev::SampleForm` and `config/routes/dev.rb`.
9. Write the system spec.
10. Update `docs/architecture.md` "Later" section.

## Open questions

None.

## Implementation notes

- Gem versions: `view_component` 4.25.0, `capybara` 3.40.0, `cuprite` 1.0 (with `ferrum` 1.0.0).
- `config/application.rb` adds `config/locales/**/*.{rb,yml}` to `config.i18n.load_path`.
  Rails loads only `config/locales/*.yml` by default, so `config/locales/en/ui.en.yml` was not loaded.
- `config/initializers/form_builder.rb` sets `ActionView::Base.default_form_builder` inside
  `config.to_prepare`, because `UiFormBuilder` is autoloaded and must not be used while the app boots.
  `field_error_proc` is set with `ActiveSupport.on_load(:action_view)`.
- The `ui--modal` controller sits on `<body>` in `layouts/application.html.erb`. A Stimulus action needs
  its controller on the same element or an ancestor, so this lets a trigger anywhere on the page open
  a modal by id. Later layouts (specs 002 and 003) must keep `data-controller="ui--modal"` on `<body>`.
- `Ui::FlashComponent` renders a `#flash` container, so later specs can replace it with Turbo Streams.
- `Ui::ButtonComponent.classes(variant:, size:, disabled:)` is a class method, reused by
  `UiFormBuilder#submit` and the dropdown trigger.
- `Ui::IconComponent` also rejects names outside `[a-z0-9-]`, so a name can never leave the icon folder.
- Heroicons were taken from `npm pack heroicons@2.2.0` into `tmp/heroicons/` (git ignored), not from `package.json`.
- The gallery's sample text is hard-coded in the view. It is a developer page, not product copy.
- Ruby moved from 3.4.7 to 3.4.13 (`.ruby-version`, `Dockerfile`) because Brakeman flagged CVE-2026-132825.
  Ruby 3.4.13 comes from Homebrew `ruby@3.4`, not `ruby`, which is now 4.0.
- Test setup also turns on `Capybara.enable_aria_label` (icon-only buttons are found by `aria-label`),
  includes `ActiveSupport::Testing::TimeHelpers`, and defines a `not_change` negated matcher.
