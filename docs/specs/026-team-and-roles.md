# 026: Team members, roles and invitations

| | |
|---|---|
| **Status** | Done |
| **Phase** | 5 |
| **Depends on** | 025 |
| **Domain** | Accounts |

## Goal

An owner or admin invites people by email with a role. Members log in and work in the shared workspace.
Notify-only people only receive alerts. Owners manage roles, remove people and transfer ownership.
A person in several workspaces switches between them from the account menu.

## Roles (spec 000 §5)

| Action | owner | admin | member | notify_only |
|---|---|---|---|---|
| Log in | yes | yes | yes | no |
| Monitors, incidents, status pages, maintenance | yes | yes | yes | no |
| Alert channels, storm settings | yes | yes | no | no |
| Invite, remove, change roles | yes | yes, but not owners and not to `owner` | no | no |
| Transfer ownership, billing (spec 032), delete workspace | yes | no | no | no |
| Receives alerts by email | yes | yes | yes | yes |

There is always at least one owner.

## Out of scope

- Seat limits and paid seats. Spec 031.
- SSO and SCIM. Not in v1.
- Custom roles. Not in v1.
- Audit log. Not in v1.

## User flow

### Invite

1. Sidebar "Team". Members table (name, email, role, joined) and pending invitations.
2. "Invite people": email (one or many, comma separated, max 20), role (Admin, Member, Notify only), "Send invitations".
3. The invitee gets "Samay invited you to Samay's workspace on Upscope" with "Accept invitation" (valid 7 days).

### Accept

| Invitee situation | Flow |
|---|---|
| Logged in with the invited email | Clicks link, sees "Join {workspace} as {role}?", clicks "Join". Lands in the workspace |
| Has an Upscope user, not logged in | Clicks link, logs in (link remembered in the session), then the join page |
| No Upscope user, role is not notify_only | Sign up page with the email fixed and read-only. No own workspace is created. The user is confirmed (the link proved the email). Lands in the workspace |
| Notify only (any case) | Page "Receive alerts from {workspace}?" with "Accept". Creates a user if needed, with a random password and confirmed email, and the membership. That user cannot log in |
| Logged in with a different email | "This invitation is for x@y.com. Log out and open the link again." |
| Expired or revoked | "This invitation is no longer valid. Ask for a new one." |

### Manage

- Change role from a select in the row (rules from the table). Remove member (confirm modal). Resend or revoke an invitation.
- Owner row menu on another member: "Make owner" (adds an owner). An owner can step down to admin only if another owner exists.
- Any non-owner can "Leave workspace" from the account menu.

### Switch workspace

- Account menu (spec 003) lists workspaces when the user has more than one: name and role, the current one checked.
- Choosing one sets `session[:account_id]` and reloads to `/`.

## Pages and UI

### Routes

```ruby
resources :memberships, path: "team", only: %i[index update destroy]
resources :invitations, only: %i[create destroy] do
  resource :resend, only: :create, module: :invitations
end
resource :current_account, only: :update            # switch workspace
resource :leave, only: :create, controller: "leaves" # leave current workspace
```

Public (no login required):

```ruby
resources :invitation_acceptances, path: "invite", param: :token, only: %i[show update]
```

| Method | Path | Controller#action | Result |
|---|---|---|---|
| GET | `/team` | `Dashboard::MembershipsController#index` | Members and invitations |
| PATCH | `/team/:id` | `#update` | Change role |
| DELETE | `/team/:id` | `#destroy` | Remove member |
| POST | `/invitations` | `Dashboard::InvitationsController#create` | Invite |
| DELETE | `/invitations/:id` | `#destroy` | Revoke |
| POST | `/invitations/:invitation_id/resend` | `Dashboard::Invitations::ResendsController#create` | Resend |
| PATCH | `/current_account` | `Dashboard::CurrentAccountsController#update` | Switch |
| POST | `/leave` | `Dashboard::LeavesController#create` | Leave |
| GET | `/invite/:token` | `InvitationAcceptancesController#show` | Accept page (routes to the right case) |
| PATCH | `/invite/:token` | `#update` | Accept (and sign up when needed) |

Navigation: `Item.new(key: :team, label_key: "dashboard.nav.team", icon: "users", path_helper: :memberships_path)`, after Maintenance. Copy icon `users`.

### Copy

`config/locales/en/team.en.yml`: role names and one-line descriptions (shown under the role select), invite email, accept page texts, errors ("A workspace needs at least one owner.", "You cannot change your own role.").

## Data

### Tables

`invitations`

| Column | Type | Null | Notes |
|---|---|---|---|
| `id` | bigint | no | PK |
| `account_id` | bigint | no | FK, cascade |
| `invited_by_id` | bigint | yes | FK to `users`, nullify |
| `email` | string | no | Lowercase |
| `role` | string | no | `admin`, `member`, `notify_only` (never `owner`) |
| `token_digest` | string | no | SHA-256 of the token. Unique |
| `expires_at` | timestamptz | no | 7 days |
| `accepted_at` | timestamptz | yes | |
| `revoked_at` | timestamptz | yes | |
| `created_at`, `updated_at` | timestamptz | no | |

Unique partial index (`account_id`, `email`) where `accepted_at IS NULL AND revoked_at IS NULL` (one open invite per email).

### Models

- `Invitation`: `generate_token` returns a raw token (`SecureRandom.urlsafe_base64(32)`) and stores its digest. `find_by_token(raw)` digests and looks up. Scopes `open`, `expired`.
- `Membership`: validation "last owner" (cannot change or delete the last owner), role change rules live in the policy.
- `User#notify_only_everywhere?` (from spec 003) unchanged.

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Accounts::InviteMembers` | `app/services/accounts/invite_members.rb` | Parse emails, skip existing members, create or refresh open invites, send emails |
| `Accounts::AcceptInvitation` | `app/services/accounts/accept_invitation.rb` | Create membership (and user when needed), email channel (spec 007), mark accepted. One transaction |
| `Accounts::ChangeRole` | `app/services/accounts/change_role.rb` | Role change with owner rules |
| `Accounts::RemoveMember` | `app/services/accounts/remove_member.rb` | Delete membership (cascades the email channel), keep the user |
| `InvitationMailer` | `app/mailers/invitation_mailer.rb` | Invite email |
| `MembershipPolicy`, `InvitationPolicy` | `app/policies/` | Table above |

### Current account (spec 003 change)

`Dashboard::BaseController#set_current_account`: use `session[:account_id]` if the user has a membership there and it is not `notify_only`; else the oldest membership that is not `notify_only`; store the choice in the session.

### Sign up through an invitation

- `Users::RegistrationsController` (spec 002): when `session[:invitation_token]` is present and valid, the email is taken from the invitation, `Accounts::BuildOwnerAccount` is **not** called, the user is confirmed on save (`skip_confirmation!`), and `AcceptInvitation` runs in the same transaction.

### Policy updates

Update every existing policy to match the roles table. Add a shared spec `spec/support/shared_examples/role_permissions.rb` used by every policy spec.

## Edge cases

| Case | Expected behavior |
|---|---|
| Invite an existing member | Skipped, listed in the notice "Already members: a@b.com" |
| Invite the same email twice | The open invite is refreshed (new token, new expiry), old link stops working |
| Admin tries to remove an owner | 403 flash |
| Last owner tries to step down or leave | Error "A workspace needs at least one owner." |
| Removed member is logged in | Next request: their current workspace is gone; they switch to another or see the "no workspace" message (spec 003) |
| Notify-only user tries to log in | Blocked (spec 003) |
| Token from the email used after acceptance | "no longer valid" page |
| Invitee's user exists with a different case email | Matched case insensitively |

## Security

- Tokens stored as digests. 7 day expiry. Single use.
- Accepting proves email ownership, which keeps the "alerts only to confirmed people" rule of spec 007.
- Role changes checked by policy and by the last-owner rule in the model.
- `session[:account_id]` is always re-checked against memberships.
- Rate limit invitations: 50 per hour per account.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/invitation_spec.rb` | Token digest, scopes, one open invite |
| `spec/models/membership_spec.rb` | Extend: last owner rule |
| `spec/services/accounts/invite_members_spec.rb` | Parsing, skips, refresh, limit 20 |
| `spec/services/accounts/accept_invitation_spec.rb` | Every case in the accept table |
| `spec/services/accounts/change_role_spec.rb`, `remove_member_spec.rb` | Rules |
| `spec/policies/*_spec.rb` | All policies follow the roles table (shared examples) |
| `spec/requests/dashboard/memberships_spec.rb`, `invitations_spec.rb`, `current_accounts_spec.rb`, `leaves_spec.rb` | Actions and permissions |
| `spec/requests/invitation_acceptances_spec.rb` | Every accept case including sign up without own workspace |
| `spec/system/team_spec.rb` | Invite, accept as new user in another session, switch workspace, change role, remove |

## Done when

- [x] Every task below is complete.
- [x] The roles table is enforced everywhere, proven by policy specs.
- [x] Invite, accept (all cases), switch, leave, remove and ownership rules work.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. `invitations` table and model, membership rules. Specs.
2. Policies update with shared role examples. Specs.
3. `InviteMembers`, mailer, invitations controllers. Specs.
4. `AcceptInvitation`, acceptance controller, sign-up path changes. Specs.
5. Team page, role change, remove, ownership, leave. Specs.
6. Current account switching in the base controller and account menu. Specs.
7. System spec.

## Open questions

None.

## Implementation notes

- Migration `20261210200620_create_invitations`.
- The raw token travels to the mail job sealed with `Invitation.seal` (`ActiveSupport::MessageEncryptor`), so the
  job queue never holds it in clear. Only `token_digest` is stored.
- The 50 per hour limit counts invitations created or refreshed in the last hour (`InviteMembers::PER_HOUR`),
  including resends, instead of counting requests.
- The last owner rule lives in `Membership` (validation on role change, `before_destroy` on removal). It is skipped
  when the account or the user is deleted (`destroyed_by_association`). Services lock the account row, so two owners
  cannot step down at once.
- Owners change only their own role (step down to admin) and use "Make owner" on others; they cannot demote another
  owner. Admins manage non-owners only. Members see the team list read-only, without invitations.
- The acceptance controller is `Public::InvitationAcceptancesController` on `ApplicationController` (Devise helpers),
  with the `auth` layout and a rate limit on accept.
- Sign up through an invitation keeps the token in `session[:invitation_token]`. The email field is read-only and the
  submitted email is ignored.
- `roles_table_spec.rb` runs every policy through the shared example `role permissions`. Older request specs that
  demoted the only owner now use `update_column`.
