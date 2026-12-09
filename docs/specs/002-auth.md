# 002: Sign up, log in, email confirmation, password reset

| | |
|---|---|
| **Status** | Done |
| **Phase** | 0 |
| **Depends on** | 001 |
| **Domain** | Accounts |

## Goal

A visitor can create an Upscope account, confirm their email, log in, log out, reset a
forgotten password, and get unlocked after too many failed attempts.
Sign up creates a `User`, an `Account` (workspace) and an `owner` `Membership` in one step.

## Out of scope

- Sidebar, account menu and the real logged-in layout. Spec 003.
- Inviting team members and other roles in use. Spec 026.
- Changing name, email, timezone or password from settings, deleting the account, 2FA. Spec 027.
- Log in with Google or GitHub. Not in v1.
- Marketing home page. Not in v1. Logged-out visitors to `/` go to `/login`.

## User flow

### Sign up

1. Visitor opens `/signup`.
2. Fills Full name, Email, Password. A hidden field holds the browser timezone.
3. Clicks "Create account".
4. Sees `/login` with the notice "Check your email to confirm your account."
5. Opens the email, clicks "Confirm my account".
6. Lands on `/login` with "Your email is confirmed. You can log in now."

### Log in and out

1. User opens `/login`, enters email and password, optional "Remember me".
2. Lands on `/` (the placeholder home, see Pages).
3. Clicks "Log out". Lands on `/login` with "You are logged out."

### Forgot password

1. On `/login`, clicks "Forgot password?".
2. Enters email on `/password/new`, clicks "Send reset link".
3. Always sees the same notice, whether or not the email exists (paranoid mode).
4. Opens the email, sets a new password on `/password/edit`, is logged in, lands on `/`.

### Locked account

1. After 10 wrong passwords in a row, the account locks.
2. An unlock email is sent. The account also unlocks by itself after 1 hour.
3. `/unlock/new` resends the unlock email.

### Confirmation email lost

1. `/confirmation/new` resends the confirmation email.

## Pages and UI

### Routes

New file `config/routes/auth.rb`, drawn in `config/routes.rb` with `draw :auth`, placed before `draw :dashboard`.

```ruby
devise_for :users,
  path: "",
  path_names: { sign_in: "login", sign_out: "logout" },
  skip: [ :registrations ],
  controllers: {
    sessions: "users/sessions",
    passwords: "users/passwords",
    confirmations: "users/confirmations",
    unlocks: "users/unlocks"
  }

# Only new and create for registrations. Account changes come in spec 027.
devise_scope :user do
  get  "signup", to: "users/registrations#new",    as: :new_user_registration
  post "signup", to: "users/registrations#create", as: :user_registration
end
```

Run `bin/rails routes -g user` after adding it. The expected paths are below. If Devise builds
different paths, adjust `path_names` until they match. Do not change the paths in this table.

| Method | Path | Controller#action | Page or result |
|---|---|---|---|
| GET | `/signup` | `Users::RegistrationsController#new` | Sign up page |
| POST | `/signup` | `Users::RegistrationsController#create` | Create user, account, membership |
| GET | `/login` | `Users::SessionsController#new` | Log in page |
| POST | `/login` | `Users::SessionsController#create` | Log in |
| DELETE | `/logout` | `Users::SessionsController#destroy` | Log out |
| GET | `/password/new` | `Users::PasswordsController#new` | Forgot password page |
| POST | `/password` | `Users::PasswordsController#create` | Send reset email |
| GET | `/password/edit` | `Users::PasswordsController#edit` | Set new password page |
| PATCH | `/password` | `Users::PasswordsController#update` | Save new password |
| GET | `/confirmation/new` | `Users::ConfirmationsController#new` | Resend confirmation page |
| POST | `/confirmation` | `Users::ConfirmationsController#create` | Resend confirmation email |
| GET | `/confirmation` | `Users::ConfirmationsController#show` | Confirm from email link |
| GET | `/unlock/new` | `Users::UnlocksController#new` | Resend unlock page |
| POST | `/unlock` | `Users::UnlocksController#create` | Resend unlock email |
| GET | `/unlock` | `Users::UnlocksController#show` | Unlock from email link |

Registration edit, update, destroy and cancel routes must **not** exist. The `skip` plus
`devise_scope` block above does this. The route names `new_user_registration` and
`user_registration` keep Devise's own views and links working.

### Root

In `config/routes/dashboard.rb`:

```ruby
authenticated :user do
  root "dashboard/homes#show", as: :authenticated_root
end

unauthenticated do
  root to: redirect("/login")
end
```

`Dashboard::HomesController#show` is a **placeholder** in this spec:
the auth layout card with "You are logged in as {name}." and a "Log out" button.
Spec 003 replaces the view with the real dashboard shell. Keep it that small.

### Layout

`app/views/layouts/auth.html.erb`:

- Full height `bg-canvas`, content centered, max width 420px.
- "Upscope" wordmark above the card (text with a green dot, no image yet).
- `Ui::FlashComponent` above the card.
- The page inside a `Ui::CardComponent`.
- Footer links below the card, set per page with `content_for :auth_footer`.

All `Users::*` controllers use `layout "auth"`. `Dashboard::HomesController` also uses it, until spec 003.

### Screens

| Page | Title | Fields | Primary button | Footer links |
|---|---|---|---|---|
| Sign up | Create your account | Full name, Email, Password (hint: "At least 8 characters"), hidden Timezone | Create account | "Already have an account? Log in" |
| Log in | Log in to Upscope | Email, Password, Remember me (checkbox) | Log in | "Forgot password?", "Don't have an account? Sign up", "Didn't get the confirmation email?" |
| Forgot password | Reset your password | Email | Send reset link | "Back to log in" |
| Set new password | Choose a new password | New password, Confirm new password | Save password | "Back to log in" |
| Resend confirmation | Resend confirmation email | Email | Resend email | "Back to log in" |
| Resend unlock | Unlock your account | Email | Resend unlock email | "Back to log in" |

- Generate the views with `bin/rails generate devise:views users` after setting
  `config.scoped_views = true`, then rewrite each one with `UiFormBuilder` and UI components.
  Delete nothing: views not used by a route stay for the user to remove, and are listed in **Implementation notes**.
- Every form uses `data: { turbo: true }` (default). Devise errors render with status 422 through the existing responder config.
- Password fields use `autocomplete="current-password"` on log in and `autocomplete="new-password"` on sign up and reset.
- Email fields use `autocomplete="email"` and `autofocus` on the first field of each page.

### Timezone field

- Stimulus controller `auth--timezone` in `app/javascript/controllers/auth/timezone_controller.js`.
- On connect, sets the hidden field to `Intl.DateTimeFormat().resolvedOptions().timeZone` (an IANA name such as `Asia/Kolkata`).
- If JavaScript is off or the value is invalid, the server uses `"Etc/UTC"`.

### Emails

Devise mailer views under `app/views/users/mailer/`, using `layouts/mailer`:

| Email | Subject | Button |
|---|---|---|
| Confirmation | Confirm your Upscope account | Confirm my account |
| Reset password | Reset your Upscope password | Reset password |
| Unlock | Unlock your Upscope account | Unlock my account |
| Email changed | Your Upscope email was changed | (none) |
| Password changed | Your Upscope password was changed | (none) |

- Sender: `ENV.fetch("MAILER_FROM", "Upscope <no-reply@upscope.local>")`, set in `config/initializers/devise.rb` and `ApplicationMailer`.
- Add `MAILER_FROM` to `upscope-app/.env.example`.
- Enable `config.send_password_change_notification = true`.
- In development, emails open at `/letter_opener`.

### Copy

All in `config/locales/en/auth.en.yml`, overriding Devise keys where needed (`devise.registrations.signed_up_but_unconfirmed`, and so on).

| When | Message |
|---|---|
| After sign up | Check your email to confirm your account. |
| After confirming | Your email is confirmed. You can log in now. |
| Log in before confirming | Please confirm your email first. Check your inbox or resend the email. |
| Wrong email or password | Wrong email or password. |
| One attempt left before lock | One more wrong attempt will lock your account. |
| Locked | Your account is locked. We sent you an email to unlock it. |
| Reset requested (paranoid) | If that email has an account, you will get a reset link in a few minutes. |
| Password changed | Your password is changed. You are logged in. |
| Logged out | You are logged out. |
| Rate limited | Too many attempts. Please wait a few minutes and try again. |

## Data

### Tables

`accounts`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | bigint | no | | PK |
| `name` | string | no | | Max 100 |
| `timezone` | string | no | `"Etc/UTC"` | IANA name |
| `created_at`, `updated_at` | timestamptz | no | | |

`users`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | bigint | no | | PK |
| `name` | string | no | | Max 100 |
| `email` | string | no | `""` | Unique index, stored lowercase |
| `encrypted_password` | string | no | `""` | Devise |
| `timezone` | string | no | `"Etc/UTC"` | IANA name |
| `reset_password_token` | string | yes | | Unique index |
| `reset_password_sent_at` | timestamptz | yes | | |
| `remember_created_at` | timestamptz | yes | | |
| `confirmation_token` | string | yes | | Unique index |
| `confirmed_at` | timestamptz | yes | | |
| `confirmation_sent_at` | timestamptz | yes | | |
| `unconfirmed_email` | string | yes | | For email change in spec 027 |
| `failed_attempts` | integer | no | `0` | Lockable |
| `unlock_token` | string | yes | | Unique index |
| `locked_at` | timestamptz | yes | | |
| `created_at`, `updated_at` | timestamptz | no | | |

`memberships`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | bigint | no | | PK |
| `account_id` | bigint | no | | FK to `accounts`, indexed |
| `user_id` | bigint | no | | FK to `users`, indexed |
| `role` | string | no | `"owner"` | Enum: `owner`, `admin`, `member`, `notify_only` |
| `created_at`, `updated_at` | timestamptz | no | | |

Indexes:

- `index_memberships_on_account_id_and_user_id`, unique.
- `index_memberships_on_user_id`.

### Migrations

1. `CreateAccounts`
2. `DeviseCreateUsers`: start from `bin/rails generate devise User`, then edit it to match the table above (add `name`, `timezone`, uncomment confirmable and lockable columns, use `timestamptz` where Rails defaults allow).
3. `CreateMemberships`

All three are new tables, so `strong_migrations` has no concerns. Use `t.references ... foreign_key: true`.

Check `config/application.rb`: if Rails 8.1 defaults do not already use `timestamptz` for `datetime` on PostgreSQL, add
`ActiveRecord::ConnectionAdapters::PostgreSQLAdapter.datetime_type = :timestamptz` in an initializer **before** writing these migrations, and note it in **Implementation notes**.

### Models

| Model | File | Associations | Validations | Other |
|---|---|---|---|---|
| `Account` | `app/models/account.rb` | `has_many :memberships, dependent: :destroy`, `has_many :users, through: :memberships` | `name` present, max 100. `timezone` valid (`TimezoneValidator`) | |
| `User` | `app/models/user.rb` | `has_many :memberships, dependent: :destroy`, `has_many :accounts, through: :memberships` | `name` present, max 100. `timezone` valid (`TimezoneValidator`) | Devise modules below |
| `Membership` | `app/models/membership.rb` | `belongs_to :account`, `belongs_to :user` | `user_id` unique per `account_id` | `enum :role, { owner: "owner", admin: "admin", member: "member", notify_only: "notify_only" }, validate: true` |

`User` Devise setup, with user-only options passed in the model so `AdminUser` is not affected:

```ruby
devise :database_authenticatable, :registerable, :recoverable, :rememberable,
       :validatable, :confirmable, :lockable,
       password_length: 8..128,
       lock_strategy: :failed_attempts, unlock_strategy: :both,
       maximum_attempts: 10, unlock_in: 1.hour,
       allow_unconfirmed_access_for: 0.days,
       confirm_within: 3.days,
       remember_for: 2.weeks
```

Verify each option name against the installed Devise version before use. If an option
cannot be set per model, set it in the initializer and confirm `AdminUser` is unaffected
(it does not include `confirmable` or `lockable`).

Timezone validation lives in one validator: `app/validators/timezone_validator.rb`
(`validates :timezone, timezone: true`). It accepts any name `TZInfo::Timezone.get` accepts.

Global Devise initializer changes (affect both user types, all safe for admins):

- `config.paranoid = true`
- `config.mailer_sender` from `MAILER_FROM`
- `config.scoped_views = true`
- `config.send_password_change_notification = true`
- `config.last_attempt_warning = true`

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Users::RegistrationsController` | `app/controllers/users/registrations_controller.rb` | Permit `name`, `timezone`. Build the owner account. Rate limit |
| `Users::SessionsController` | `app/controllers/users/sessions_controller.rb` | Rate limit only |
| `Users::PasswordsController` | `app/controllers/users/passwords_controller.rb` | Rate limit only |
| `Users::ConfirmationsController` | `app/controllers/users/confirmations_controller.rb` | Rate limit only. After confirm, go to `/login` |
| `Users::UnlocksController` | `app/controllers/users/unlocks_controller.rb` | Rate limit only |
| `Accounts::BuildOwnerAccount` | `app/services/accounts/build_owner_account.rb` | Builds (does not save) an `Account` and an `owner` `Membership` on a new user |
| `Dashboard::HomesController` | `app/controllers/dashboard/homes_controller.rb` | Placeholder home. `before_action :authenticate_user!` |
| `TimezoneValidator` | `app/validators/timezone_validator.rb` | Valid IANA name check |

### Sign up logic

`Users::RegistrationsController#build_resource(hash = {})`:

1. Call `super`.
2. If `resource.timezone` is blank or invalid, set `"Etc/UTC"`.
3. Call `Accounts::BuildOwnerAccount.new(resource).call`.

`Accounts::BuildOwnerAccount#call`:

1. Build `Account.new(name: "#{user.name}'s workspace", timezone: user.timezone)`.
   If `user.name` is blank, use `"My workspace"`; the user is invalid anyway and will see the error.
2. Build `user.memberships.build(account: account, role: :owner)`.
3. Return the account.

Devise then calls `resource.save`. Saving the user saves the membership, which saves the
new account first (`belongs_to` autosaves a new record). All three rows are written in one
transaction. A spec must prove that a failed save writes none of them.

### Rate limits

New file `config/initializers/rate_limit_store.rb`:

```ruby
# Rails' rate_limit uses the cache store. The test env uses :null_store,
# which never counts, so tests get their own memory store.
RATE_LIMIT_STORE = Rails.env.test? ? ActiveSupport::Cache::MemoryStore.new : Rails.cache
```

Clear it before each request and system spec in `spec/support/rate_limit.rb`.

| Controller | Action | Limit | By |
|---|---|---|---|
| Sessions | `create` | 10 per 3 minutes | IP |
| Registrations | `create` | 5 per 10 minutes | IP |
| Passwords | `create` | 5 per 10 minutes | IP |
| Confirmations | `create` | 5 per 10 minutes | IP |
| Unlocks | `create` | 5 per 10 minutes | IP |

Each uses `rate_limit to:, within:, only: :create, store: RATE_LIMIT_STORE,
with: -> { redirect_to new_user_session_path, alert: t("auth.rate_limited"), status: :see_other }`.
Put the shared `with:` lambda in a concern `app/controllers/concerns/auth_rate_limited.rb`.

### Strong parameters

| Action | Permitted |
|---|---|
| Sign up | `name`, `email`, `password`, `timezone` |

Sign up has no password confirmation field, to keep the form short. Devise `validatable`
only checks the confirmation when it is sent. The reset password page does have it.

### Seeds

Add to `db/seeds.rb`, development only, after the admin user:
a confirmed `User` from `DEMO_USER_EMAIL` and `DEMO_USER_PASSWORD` env vars, with its account
and owner membership, created only if missing. Add both keys to `.env.example`.
Use `find_or_create_by!` and `confirm` so running seeds twice is safe.

## Edge cases

| Case | Expected behavior |
|---|---|
| Email with capitals or spaces | Saved lowercase and stripped (Devise `case_insensitive_keys`, `strip_whitespace_keys`) |
| Email already taken | Paranoid mode: sign up still shows "Email has already been taken" on the field. This is Devise behavior and acceptable for sign up |
| Timezone `"Mars/Base"` from a tampered form | Saved as `"Etc/UTC"`, no error shown |
| Confirmation link older than 3 days | Error "Confirmation link expired. Request a new one." and a link to `/confirmation/new` |
| Confirmation link used twice | Message "Your email is already confirmed. Please log in." |
| Logged-in user opens `/login` or `/signup` | Redirect to `/` |
| Logged-out user opens `/` | Redirect to `/login` |
| Reset link used after password changed | Devise invalidates it. Show "Reset link is invalid or expired." |
| Sign up save fails halfway | No account, user or membership row exists |

## Security

- Paranoid mode on: reset, unlock and confirmation pages never reveal if an email exists.
- Unconfirmed users cannot log in. This stops alert emails going to addresses nobody owns.
- Lock after 10 failures. Rate limits per IP on every POST.
- `expire_all_remember_me_on_sign_out` stays `true`.
- Passwords: 8 to 128 characters. No other rules (NIST guidance).
- Session cookie stays Rails default (encrypted, `HttpOnly`). In `config/environments/production.rb`, uncomment `config.assume_ssl = true` and `config.force_ssl = true` (both are commented out in the generated file), so cookies are `Secure` and HTTP redirects to HTTPS. Keep the existing `/up` exclusion if one is added for health checks.
- `AdminUser` login at `/admin/login` is not changed.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/account_spec.rb` | Validations, associations, timezone validation |
| `spec/models/user_spec.rb` | Validations, Devise modules present, email normalization, timezone validation |
| `spec/models/membership_spec.rb` | Role enum values, uniqueness per account |
| `spec/validators/timezone_validator_spec.rb` | Valid IANA names pass, junk fails, nil fails |
| `spec/services/accounts/build_owner_account_spec.rb` | Builds account name, owner role, uses user timezone, fallback name |
| `spec/requests/users/registrations_spec.rb` | Sign up creates 1 user, 1 account, 1 owner membership. Invalid input creates none and returns 422. Bad timezone falls back to UTC. Edit and destroy routes do not exist. 6th POST in 10 minutes is rate limited. `POST /signup` is the create path |
| `spec/requests/users/sessions_spec.rb` | Confirmed user logs in. Unconfirmed user cannot. 10 failures lock the account. 11th POST in 3 minutes is rate limited. Logout works |
| `spec/requests/users/passwords_spec.rb` | Same notice for known and unknown email. Reset with valid token changes password |
| `spec/requests/users/confirmations_spec.rb` | Valid token confirms. Expired token shows the error |
| `spec/requests/dashboard/homes_spec.rb` | Logged out: redirect to `/login`. Logged in: 200 with the user name |
| `spec/mailers/devise_emails_spec.rb` | Each email has the subject, sender and link from this spec |
| `spec/system/auth_spec.rb` | Sign up, open confirmation link from the delivered email, log in, see home, log out |

Factories: `spec/factories/accounts.rb`, `users.rb` (confirmed by default, trait `:unconfirmed`, trait `:with_account` that adds an owner membership), `memberships.rb`.

## Done when

- [x] Every task below is complete.
- [x] Every route in "Routes" exists with the exact path, and registration edit and destroy do not.
- [x] A new visitor can sign up, confirm, log in and log out in the browser in development.
- [x] Sign up writes user, account and membership together, or nothing.
- [x] Emails show in `/letter_opener` with the subjects from this spec.
- [x] Admin login at `/admin/login` still works.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.
- [x] `.env.example` has `MAILER_FROM`, `DEMO_USER_EMAIL`, `DEMO_USER_PASSWORD`.
- [x] `assume_ssl` and `force_ssl` are on in production.

## Tasks

1. Check the `timestamptz` default (see Migrations). Add the initializer if needed.
2. `Account` model and migration, with spec. `TimezoneValidator` with spec.
3. `User` with Devise (generator, then edit migration and model), with spec.
4. `Membership` model and migration, with spec. Factories.
5. `Accounts::BuildOwnerAccount`, with spec.
6. Devise initializer changes, mailer sender, `.env.example` keys, `assume_ssl` and `force_ssl` in production.
7. `config/routes/auth.rb`, root routes, `Dashboard::HomesController` placeholder.
8. `Users::*` controllers, rate limit store and concern, with request specs.
9. Auth layout and all auth views with UI components. Timezone Stimulus controller.
10. Mailer views and copy, with mailer spec.
11. Seeds for the demo user.
12. System spec for the full flow.

## Open questions

None.

## Implementation notes

- Devise 5.0.4. Every per-model option in the `User` model is supported per model (checked in the gem), so `AdminUser` is unaffected.
- Rails 8.1 still defaults `datetime_type` to `:timestamp`, so `config/initializers/timestamptz.rb` sets `:timestamptz`
  with `ActiveSupport.on_load(:active_record_postgresqladapter)`.
- `DeviseCreateUsers` was written by hand from the Devise 5.0.4 template instead of running `generate devise User`,
  because the generator also edits `config/routes.rb` and adds files this spec does not want.
- `memberships.account_id` has no single-column index. The unique (`account_id`, `user_id`) index covers it.
- The logged-out root uses `redirect("/login", status: 302)`. The default is 301, which browsers cache,
  and that would loop between `/` and `/login` after log in.
- `Users::SessionsController#after_sign_out_path_for` returns `/login`, so the "You are logged out." notice
  is not lost in the extra `/` redirect.
- **Conflict, open:** with `config.paranoid = true`, Devise 5 never shows the `locked` and `last_attempt`
  messages (see `Devise::Models::Lockable#unauthenticated_message`). The account still locks and the unlock
  email is still sent. The copy keys exist. Paranoid stays on until the user decides.
- `Accounts::BuildOwnerAccount` cuts the user name so the account name stays within 100 characters.
- `UiFormBuilder` gained a `label:` option, for "New password" and "Confirm new password" on the reset page.
- `config.parent_mailer = "ApplicationMailer"`, so Devise emails use `layouts/mailer`.
  The email button uses inline styles with hex colors, because emails cannot load Tailwind.
- Production also turns on the `/up` exclusion in `config.ssl_options`, so health checks over HTTP keep working.
- Generated Devise views not used by any route, left for the user to remove:
  `app/views/users/registrations/edit.html.erb`, `app/views/users/shared/_error_messages.html.erb`,
  `app/views/users/shared/_links.html.erb`.
- The reset page shows a token error as a message above the form, because the token is a hidden field.
- An expired confirmation link renders the resend page with status 200, not 422. Devise 5.0.4 calls `render :new`
  without a status there (see the TODO in `Devise::ConfirmationsController#show`). The error text is shown.
- A failed sign up save returns 422: Rails maps `ActiveRecord::RecordNotSaved` to 422, and the transaction
  rolls back the user, account and membership.
- `spec/requests/admin/login_spec.rb` proves admin login still works and that an app user cannot open `/admin`.
- Checked in development on 2026-12-09: `/signup` POST created the user, account and owner membership with the
  browser timezone, and the confirmation email showed in `/letter_opener` with its subject.
