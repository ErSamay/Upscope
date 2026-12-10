# 027: Settings: profile, workspace, security, 2FA, delete

| | |
|---|---|
| **Status** | Done |
| **Phase** | 5 |
| **Depends on** | 026 |
| **Domain** | Accounts |

## Goal

A settings area with a left menu, like the research: the user edits their profile and timezone, changes email
(with reconfirmation) and password, turns on two-factor authentication with backup codes, and deletes their
user. Owners edit the workspace name and timezone and can delete the workspace.

## Out of scope

- Billing pages. Spec 032.
- Notification preferences beyond the monthly report toggle (spec 028 adds it to "Notifications").
- SLA pages. Spec 029 adds an item to this menu.
- Login history and active sessions list. Not in v1.

## Pages and UI

### Layout

`app/views/layouts/settings.html.erb` nests inside the dashboard layout: a left sub-menu and the content. Sub-menu items, in order:
Profile, Workspace (owner and admin only), Security, Notifications (added by spec 028), SLA (spec 029), Billing (spec 032).
Account menu (spec 003) gains "Settings" above "Log out".

### Routes

```ruby
namespace :settings do
  resource :profile, only: %i[show update]
  resource :workspace, only: %i[show update destroy]
  resource :security, only: :show
  resource :password, only: :update
  resource :two_factor, only: %i[new create destroy]
  resource :backup_codes, only: :create
  resource :user_deletion, only: %i[create]
end
get "/settings", to: redirect("/settings/profile")
```

Public: `get "/account_deletion/:token", to: "account_deletions#show"` and `post ... #create` (email confirmation step).
Log in: `Users::SessionsController` gets a second step `GET/POST /login/two_factor` (`Users::TwoFactorLoginsController#new` and `#create`).

### Profile

| Card | Fields |
|---|---|
| Profile | Full name, Timezone (select of IANA zones grouped by region, showing the GMT offset, like the research) |
| Email | Current email. "Change email" field. On save, Devise reconfirmable sends a link to the new address; the card shows "Waiting for confirmation of new@x.com" with "Cancel change" |

Each card has its own Save button (research pattern).

### Workspace (owner and admin)

Name, timezone (used by status pages, reports and channel messages). Owner only: "Delete workspace" danger card.

### Security

| Card | Content |
|---|---|
| Change password | Current, new, confirm. Note: "You will be logged out of other sessions." |
| Two-factor authentication | Off: "Set up 2FA" (opens `new`). On: "On since {date}", "Regenerate backup codes", "Turn off" (needs current password and a code) |

### 2FA setup (`/settings/two_factor/new`)

1. Show a QR code (SVG from `rqrcode`) and the secret in text for manual entry.
2. Field "Code from your app". Submit.
3. On success, show 10 backup codes once with "Download" (text file) and "I saved them". 2FA is now on.

The pending secret is kept in the encrypted session until confirmed, not in the database.

### Log in with 2FA

1. Email and password as before. If the user has 2FA on, Upscope does **not** sign in yet: it stores the user id and a timestamp in the session and redirects to `/login/two_factor`.
2. Field "Code" accepts a 6 digit TOTP or a backup code. Valid: signed in. 5 failures in 5 minutes: back to the login page with "Too many attempts."
3. The pending state expires after 5 minutes.

### Delete

| Action | Who | Flow |
|---|---|---|
| Delete my user | Any user | Card on Profile. Blocked if the user is the only owner of a workspace that has other members ("Transfer ownership first"). Otherwise: confirm modal with password, then an email "Confirm deleting your Upscope user" with a link (valid 1 hour). Clicking it shows a final "Delete" button. Then: workspaces where the user is the only member are deleted, memberships removed, user deleted, signed out |
| Delete workspace | Owner | Card on Workspace. Confirm modal: type the workspace name and password. Then the same email confirmation. Then `Accounts::DestroyAccountJob` |

Deletion is permanent and says so, like the research ("can not be recovered").

## Data

### Migrations

1. `AddTwoFactorToUsers`: `otp_secret` (string, encrypted with `encrypts`), `consumed_timestep` (integer), `otp_required_for_login` (boolean, `null: false, default: false`), `otp_backup_codes` (string array), `two_factor_enabled_at` (timestamptz). Safe column additions.
2. `CreateDeletionRequests`: `user_id` (FK cascade), `account_id` (nullable FK cascade, set for workspace deletion), `token_digest` (unique), `expires_at`, `confirmed_at`, timestamps.

### Gems

| Gem | Note |
|---|---|
| `devise-two-factor` | Latest 6.x. Follow its README for the installed version |
| `rqrcode` | Latest. SVG output only |

### `User` changes

- Replace `:database_authenticatable` with `:two_factor_authenticatable`, and add `:two_factor_backupable`.
  The gem README also requires `manager.default_strategies(scope: :user).unshift :two_factor_backupable` in the Warden block of the Devise initializer.
  Generate 10 backup codes; set the count and length with the options the installed gem version offers (check its source, the README does not list them).
  **Never load both `database_authenticatable` and `two_factor_authenticatable`**: the README warns this lets users skip 2FA.
- `encrypts :otp_secret`. Backup codes are stored hashed by the gem.
- Because the login is two-step (below), the Warden strategy is only used in the second step; the first step checks the password with `valid_password?` manually and never calls `sign_in` for 2FA users.

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Settings::*Controller` | `app/controllers/dashboard/settings/` | One per resource above, all on `Dashboard::BaseController` with `layout "settings"` |
| `Users::SessionsController#create` | (spec 002) | If the password is right and 2FA is on: set `session[:otp_user_id]` and `session[:otp_started_at]`, redirect to the 2FA step. Else normal Devise sign in |
| `Users::TwoFactorLoginsController` | `app/controllers/users/two_factor_logins_controller.rb` | Validates TOTP (`validate_and_consume_otp!`) or backup code (`invalidate_otp_backup_code!`), then `sign_in`. Rate limited |
| `Accounts::EnableTwoFactor`, `DisableTwoFactor` | `app/services/accounts/` | State changes with checks |
| `Accounts::RequestDeletion` | `app/services/accounts/request_deletion.rb` | Rules, token, email |
| `Accounts::DestroyUser` | `app/services/accounts/destroy_user.rb` | Order of deletion above |
| `Accounts::DestroyAccountJob` | `app/jobs/accounts/destroy_account_job.rb` | `maintenance` queue. Deletes the account with `destroy!`; database cascades do the rest. Raw `check_results` rows are left to age out (spec 005) |

Password change uses Devise `update_with_password`, then `bypass_sign_in(user)`. Devise stores part of the password salt in the session, so other sessions become invalid automatically. A request spec proves it.

## Edge cases

| Case | Expected behavior |
|---|---|
| Wrong current password on change | Error on the field |
| 2FA code reused within the same 30 s step | Rejected (`consumed_timestep`) |
| Backup code used | Works once |
| User loses phone and codes | Out of scope for self-service; support resets via ActiveAdmin (spec 036) |
| Change email to one already used | Error |
| Delete user who is sole owner with other members | Blocked with the message |
| Deletion link opened after 1 hour | Expired page |
| Workspace deletion while monitors are running | Jobs for missing checks discard (spec 005) |

## Security

- 2FA secret encrypted, pending secret only in the encrypted session, backup codes hashed, TOTP replay blocked, attempts rate limited.
- Two-step login never signs in before the second factor.
- Destructive actions need the password and an email confirmation.
- Workspace deletion only by owners.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/user_spec.rb` | Extend: modules (not both authenticatables), otp secret encrypted |
| `spec/services/accounts/enable_two_factor_spec.rb`, `disable_two_factor_spec.rb` | Code checks, backup codes |
| `spec/requests/users/two_factor_logins_spec.rb` | Two-step flow, TOTP, backup code, replay, expiry, rate limit, no session before step 2 |
| `spec/requests/dashboard/settings/*_spec.rb` | Each page and permission, password change logs out other sessions, email reconfirmation |
| `spec/services/accounts/request_deletion_spec.rb`, `destroy_user_spec.rb` | Rules and order |
| `spec/jobs/accounts/destroy_account_job_spec.rb` | Account and its data gone (test database only, via the app code under test) |
| `spec/system/settings_spec.rb` | Change name and timezone, set up 2FA with a code computed from the shown secret (`ROTP` from the gem), log out and in with 2FA |

## Done when

- [x] Every task below is complete.
- [x] 2FA works end to end and cannot be skipped.
- [x] Deletion needs password plus email confirmation and removes the data.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. Settings layout, menu, profile and workspace pages. Specs.
2. Email change and password change. Specs.
3. Gems, migration, `User` module swap. All auth specs from 002 green.
4. 2FA setup, backup codes, disable. Specs.
5. Two-step login. Specs.
6. Deletion requests, user and workspace deletion. Specs.
7. System spec.

## Open questions

None.

## Implementation notes

- Migrations `20261210200621` (2FA columns) and `20261210200622` (`deletion_requests`).
- Gems: `devise-two-factor` 6.4.1 (needs Devise `< 6`, Rails `< 8.2`; we run Devise 5.0.4, Rails 8.1) and `rqrcode` 3.2.0.
  Backup codes: `otp_number_of_backup_codes: 10`, `otp_backup_code_length: 5` (bytes, so 10 hex characters), set on
  the `devise` call in `User`. The options come from the gem's `lib/devise-two-factor.rb`.
- Step two of the login checks a 6 digit code as TOTP and anything else as a backup code, so a wrong TOTP never runs
  10 bcrypt compares. It counts failures in the session (5 send the visitor back) and has an IP rate limit too.
- Token handling for invitations (026) and deletion requests moved to the `DigestToken` concern.
- Changing the email also asks for the current password (account takeover guard). A taken email fails Devise's
  uniqueness check before reconfirmable moves it to `unconfirmed_email`.
- "Regenerate backup codes" asks for the password too.
- Forms whose answer is a page shown once (backup codes, the final delete button, the notify-only accept of 026) have
  Turbo off, because Turbo drops a 200 answer to a form.
- The settings layout nests in the dashboard layout through `content_for :layout_body`.
- `spec/support/routes.rb` loads routes before the suite: Rails 8 loads them lazily in test, and Devise configures
  Warden when they load, so the very first request of a run, if it was a login, failed.
