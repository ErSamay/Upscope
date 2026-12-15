# Known bugs

Running list of bugs found while reviewing specs. Newest at the bottom.
When a bug is fixed, change its status and name the test that covers it. Do not remove the row.

Status values: `Open`, `Fixed`.

| # | Found | Spec | Severity | Bug | Status |
|---|---|---|---|---|---|
| B1 | 2026-12-15 | 014 | High | Changing a heartbeat interval sets a wrong deadline | Open |
| B2 | 2026-12-15 | 001, 025 | Low | Admin CSS loads on app pages, so the Tags box has an extra border | Open |
| B3 | 2026-12-15 | 003 | Low | The open mobile menu is announced as "Open menu" to screen readers | Open |
| B4 | 2026-12-15 | 008 | Low | No gap between the Response time and Latest incidents cards | Open |
| B5 | 2026-12-15 | 008 | Decision | A monitor that was never checked shows 100% uptime | Open |

## B1: Changing a heartbeat interval sets a wrong deadline

- **Where:** `Check#reschedule_for_new_interval` in `upscope-app/app/models/check.rb`.
  Called by `Monitoring::UpdateCheck` and `Plans::ApplyPlanChange`.
- **Cause:** it uses `min(next_check_at, now + interval)` for every type. A heartbeat deadline must be
  last ping + interval + grace, and empty until the first ping (spec 014).
- **Effect:**
  - Edited before the first ping: the monitor gets a deadline and can go down instead of waiting.
  - Interval made longer: the old, shorter deadline stays, so a false alert is possible.
  - Interval made shorter: the grace period is missing, so a slightly late ping can alert.
- **Evidence:** found by reading the code. Not reproduced yet.
- **Fix idea:** a separate rule for heartbeats, with a failing test first for each of the three cases.

## B2: Admin CSS loads on app pages

- **Where:** `stylesheet_link_tag :app` in `upscope-app/app/views/layouts/`.
- **Cause:** `:app` links every stylesheet, including `active_admin.css`, which styles all text inputs.
- **Effect:** a second, light border inside the Tags box on the monitor form. Other fields may also pick up admin styles.
- **Evidence:** seen in a screenshot of `/monitors/new`. The HTML of `/login` links `active_admin.css`.
- **Fix idea:** link only `application` in the app layouts. Then check every form, because some styles
  (for example select arrows) may come from the admin CSS today.

## B3: Mobile menu has the wrong screen reader name

- **Where:** the drawer `role="dialog"` in `upscope-app/app/views/layouts/dashboard.html.erb`.
- **Cause:** its `aria-label` reuses `dashboard.drawer.open` ("Open menu"), the text of the button that opens it.
- **Effect:** a screen reader announces the open menu as "Open menu".
- **Evidence:** found by reading the code.
- **Fix idea:** give the dialog its own label, for example "Menu".

## B4: No gap between two cards on the monitor page

- **Where:** `upscope-app/app/views/dashboard/checks/_response_time.html.erb`.
- **Cause (likely):** the card sits in a `<turbo-frame>`, which is an inline element by default,
  so the vertical margin from `space-y-6` on the parent has no effect.
- **Effect:** the Response time and Latest incidents cards touch each other.
- **Evidence:** seen in a screenshot of a new monitor's page. The fix is not tried yet.
- **Fix idea:** add `class: "block"` to the frame.

## B5: A monitor that was never checked shows 100% uptime

- **Where:** `Monitoring::UptimeCalculator`, used by the monitor page.
- **Cause:** this is what spec 008 asks for (Edge cases: "never checked" shows 100% if no incident),
  and `checks_spec.rb` tests it. The code is not wrong, the rule is questionable.
- **Effect:** a new monitor claims 100% before any check ran. A heartbeat that never got a ping
  keeps showing it for as long as it waits.
- **Decision needed:** keep it, or show "No data" until the first result. A change starts in spec 008.
