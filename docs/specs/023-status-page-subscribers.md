# 023: Status page subscribers

| | |
|---|---|
| **Status** | Done |
| **Phase** | 4 |
| **Depends on** | 022 |
| **Domain** | StatusPages |

## Goal

Visitors of a status page can subscribe by email. When a service on the page goes down for more than a few
minutes, subscribers get one email; when it is back, they get another. Sign up uses double opt-in, every
email has a one-click unsubscribe, and the page owner sees the subscriber count and list.

## Rules

| Rule | Detail |
|---|---|
| Double opt-in | A subscription counts only after the visitor clicks the confirmation link (valid 48 hours) |
| Delay | "Down" goes out only if the incident is still open `subscriber_delay_minutes` after it opened (default 5, choices 0, 5, 10, 15, 30) |
| Up only after down | Subscribers get "resolved" only if they got "down" for that incident |
| Public wording | Same privacy rule as spec 021: display name only, no causes |
| Unsubscribe | Link in every email, plus `List-Unsubscribe` and `List-Unsubscribe-Post: List-Unsubscribe=One-Click` headers (RFC 8058) |
| Storm | During an alert storm (spec 020), subscriber emails still go out per incident but are grouped: one email per page listing all services that went down in that dispatch run |

## Out of scope

- SMS, RSS, webhook subscriptions for visitors. Not in v1. (RSS/Atom feed is a good later add.)
- Subscribing to single services on a page. Not in v1. Subscribers get all services of the page.
- Importing subscriber lists. Not in v1.
- Maintenance notices to subscribers. Spec 024 decides.

## User flow

### Visitor

1. On the public page, a "Subscribe to updates" button opens a small form: email field, "Subscribe".
2. Sees "Check your inbox to confirm." An email arrives: "Confirm your subscription to {page name} status".
3. Clicks "Confirm". Lands on the page with "You are subscribed."
4. Later gets "{service} is down" and "{service} is back up" emails, each with "Unsubscribe".
5. Clicking "Unsubscribe" shows a confirmation page with one button "Unsubscribe" (a GET link must not unsubscribe by itself, because mail scanners follow links). The one-click header POST does unsubscribe directly.

### Owner

1. Status page settings tab, card "Subscribers": toggle "Allow visitors to subscribe" (on), delay select, count of confirmed subscribers, link "View subscribers".
2. `/status_pages/:id/subscribers`: table of email, status (Confirmed, Pending, Unsubscribed), subscribed date, and "Remove" per row. Search by email. 50 per page.

## Pages and UI

### Routes

Public:

```ruby
scope module: :public do
  post "/status/:slug/subscriptions", to: "status_page_subscriptions#create", as: :public_status_page_subscriptions
  get  "/subscriptions/:token/confirmation", to: "subscription_confirmations#show", as: :subscription_confirmation
  get  "/subscriptions/:token/unsubscribe", to: "subscription_cancellations#new", as: :new_subscription_cancellation
  post "/subscriptions/:token/unsubscribe", to: "subscription_cancellations#create", as: :subscription_cancellation
end
```

On custom domains (spec 022), the subscribe form posts to `/subscriptions` under the same constraint block. Email links always use `APP_HOST`, so the token routes need no custom domain variant.

Dashboard:

```ruby
resources :status_pages, except: :show do
  resources :subscribers, only: %i[index destroy], module: :status_pages
end
```

| Method | Path | Controller#action | Result |
|---|---|---|---|
| POST | `/status/:slug/subscriptions` | `Public::StatusPageSubscriptionsController#create` | Create pending subscriber, send confirmation |
| GET | `/subscriptions/:token/confirmation` | `Public::SubscriptionConfirmationsController#show` | Confirm and redirect to the page with a notice |
| GET | `/subscriptions/:token/unsubscribe` | `Public::SubscriptionCancellationsController#new` | Confirm page |
| POST | `/subscriptions/:token/unsubscribe` | `#create` | Unsubscribe (form button and RFC 8058 one-click) |
| GET | `/status_pages/:status_page_id/subscribers` | `Dashboard::StatusPages::SubscribersController#index` | List |
| DELETE | `/status_pages/:status_page_id/subscribers/:id` | `#destroy` | Remove (marks unsubscribed, keeps the row to honor the opt-out) |

The confirmation GET changes state. This is the accepted double opt-in pattern. It is safe because the token is single purpose and the result is only "confirmed".

### Copy

`config/locales/en/status_pages.en.yml`: form texts, notices, email subjects:

| Email | Subject |
|---|---|
| Confirm | Confirm your subscription to {page} status |
| Down | {service} is down · {page} status |
| Grouped down | {n} services are down · {page} status |
| Up | {service} is back up · {page} status |

Bodies: service name, start time in the **account** timezone with zone, link to the status page, unsubscribe link, the page's logo if present, short footer "You get this because you subscribed to {page} status."

Note the `·` character above is a middle dot, not a dash.

## Data

### Tables

`status_page_subscribers`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | bigint | no | | PK |
| `status_page_id` | bigint | no | | FK, cascade |
| `email` | string | no | | Lowercased, stripped, max 254 |
| `token` | string | no | | `has_secure_token :token, length: 32`. Used for confirm and unsubscribe |
| `confirmation_sent_at` | timestamptz | yes | | |
| `confirmed_at` | timestamptz | yes | | |
| `unsubscribed_at` | timestamptz | yes | | |
| `created_at`, `updated_at` | timestamptz | no | | |

Unique index (`status_page_id`, `email`). Unique index on `token`.

`status_page_notifications` (one row per page, incident and event, for idempotency and the "up only after down" rule)

| Column | Type | Null | Notes |
|---|---|---|---|
| `id` | bigint | no | PK |
| `status_page_id` | bigint | no | FK, cascade |
| `incident_id` | bigint | no | FK, cascade |
| `event` | string | no | `down`, `up` |
| `sent_at` | timestamptz | yes | Null while scheduled |
| `recipients_count` | integer | no | default 0 |
| `created_at` | timestamptz | no | |

Unique index (`status_page_id`, `incident_id`, `event`).

`status_pages` new columns: `subscriptions_enabled boolean not null default true`, `subscriber_delay_minutes integer not null default 5`.

### Models

- `StatusPageSubscriber`: scopes `confirmed` (`confirmed_at` set, `unsubscribed_at` nil), `pending`. Email format validation (`URI::MailTo::EMAIL_REGEXP`). `confirm!`, `unsubscribe!`.
- `StatusPageNotification`: enum `event`.

## Backend

| Class | File | Responsibility |
|---|---|---|
| `StatusPages::Subscribe` | `app/services/status_pages/subscribe.rb` | Create or reuse the subscriber, send confirmation (throttled) |
| `StatusPages::ScheduleSubscriberNotifications` | `app/services/status_pages/schedule_subscriber_notifications.rb` | Called from `Monitoring::Hooks` after an incident opens or resolves |
| `StatusPages::NotifySubscribersJob` | `app/jobs/status_pages/notify_subscribers_job.rb` | Sends one page's notification to all its confirmed subscribers |
| `SubscriberMailer` | `app/mailers/subscriber_mailer.rb` | `confirmation`, `down`, `grouped_down`, `up` |

### `StatusPages::Subscribe#call(page, email)`

1. Normalize email. Invalid: return error.
2. Find or initialize by (`page`, `email`).
3. Already confirmed and not unsubscribed: do nothing, but return the same "Check your inbox" result (do not reveal who is subscribed).
4. If unsubscribed: clear `unsubscribed_at`, set `confirmed_at = nil` (they must confirm again).
5. If `confirmation_sent_at` is within the last hour: do not send again.
6. Else send `SubscriberMailer.confirmation` later and set `confirmation_sent_at`.

The controller rate limits `create` to 5 per hour per IP and 20 per hour per page.

### Scheduling

`Monitoring::Hooks`:

- After `OpenIncident`: for each status page of the account that contains the check and has `subscriptions_enabled`, create a `StatusPageNotification(down)` row and enqueue `NotifySubscribersJob.set(wait: delay).perform_later(notification_id)`.
- After `ResolveIncident` (any resolution): for each page, if a `down` notification for this incident has `sent_at`, create the `up` row and enqueue the job now.

`NotifySubscribersJob` (`default` queue):

1. Lock the notification. If `sent_at` set: stop.
2. `down`: if the incident is resolved, delete nothing, just stop (no email; the row stays unsent, so `up` is not sent either).
3. Grouping: for `down`, collect other unsent, due `down` notifications of the same page (other incidents that opened in the same minute) and send one `grouped_down` email instead, marking all of them sent.
4. Send to confirmed subscribers in batches of 100 with `deliver_later` per subscriber (one mail job each, `default` queue).
5. Set `sent_at`, `recipients_count`.

### One-click unsubscribe

- `SubscriberMailer` sets headers `List-Unsubscribe: <https://APP_HOST/subscriptions/TOKEN/unsubscribe>` and `List-Unsubscribe-Post: List-Unsubscribe=One-Click`.
- `SubscriptionCancellationsController#create` skips CSRF verification (`skip_forgery_protection only: :create`) because mail providers POST without our form token. The token in the URL is the authorization.

### Dashboard

`SubscribersController#index` scoped through `Current.account.status_pages.find(params[:status_page_id])`. `destroy` calls `unsubscribe!`. Policy: `owner`, `admin`.

## Edge cases

| Case | Expected behavior |
|---|---|
| Same email subscribes 5 times in a minute | One confirmation email |
| Confirmed email subscribes again | Same message, nothing sent |
| Confirmation link older than 48 hours | Page with "This link expired. Subscribe again." |
| Unsubscribed person subscribes again | Must confirm again |
| Incident shorter than the delay | No emails |
| 3 services down in the same minute | One grouped email |
| Page deleted | Subscribers cascade away |
| Owner removes a subscriber | Row kept as unsubscribed, so a re-import or bug does not mail them |
| Mail scanner opens the unsubscribe GET link | Shows the confirm page only. No change |
| 10,000 subscribers | 100 jobs of 100 mails, through the queue. Note sending limits of the SMTP provider in **Implementation notes** at deploy time |

## Security

- Double opt-in and rate limits stop the form being used to spam people.
- The subscribe response never reveals whether an email is already subscribed.
- Tokens are 32 random characters. Unsubscribe is honored forever (row kept).
- Same privacy rule as spec 021 in emails.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/status_page_subscriber_spec.rb` | Normalization, uniqueness, scopes, `confirm!`, `unsubscribe!` |
| `spec/services/status_pages/subscribe_spec.rb` | Every branch, throttle, no reveal |
| `spec/services/status_pages/schedule_subscriber_notifications_spec.rb` | Rows and jobs per page, delay, up only after sent down |
| `spec/jobs/status_pages/notify_subscribers_job_spec.rb` | Sends to confirmed only, skips resolved, grouping, idempotent |
| `spec/mailers/subscriber_mailer_spec.rb` | Subjects, privacy (no target or cause), unsubscribe headers |
| `spec/requests/public/status_page_subscriptions_spec.rb` | Create, rate limits, disabled page returns 404 for the form |
| `spec/requests/public/subscription_confirmations_spec.rb` | Confirm, expired |
| `spec/requests/public/subscription_cancellations_spec.rb` | GET shows page without change, POST unsubscribes, one-click POST without CSRF token |
| `spec/requests/dashboard/status_pages/subscribers_spec.rb` | List, search, remove, policy, other account 404 |
| `spec/system/status_page_subscribe_spec.rb` | Subscribe, open confirmation email link, see notice |

## Done when

- [x] Every task below is complete.
- [x] In development, subscribing and confirming works through `/letter_opener`, and an outage longer than the delay sends one down and one up email.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. Migrations and models, with specs.
2. `Subscribe`, mailer confirmation, public subscribe form and controllers. Specs.
3. Scheduling from hooks, `NotifySubscribersJob`, down, grouped and up mails. Specs.
4. Unsubscribe flow with one-click headers. Specs.
5. Settings card and dashboard subscribers list. Specs.
6. System spec.

## Open questions

None.

## Implementation notes

- Migrations `20261210200608` (page columns), `200609` (subscribers), `200610` (notifications).
- The subscribe form, the notice and the unsubscribe pages use no session: the form posts without a forgery token
  (as the password form of 022), and answers with a redirect to the page plus `?notice=...` (a fixed list of keys).
  The form and notice sit outside the page's fragment cache.
- Subscribing on a protected page needs the access cookie; otherwise, and when subscriptions are off, it is 404.
- Grouping: a down job also takes the page's unsent down rows whose incidents are still open and started within
  1 minute after its own (`GROUP_WINDOW`), locked with `SKIP LOCKED`, and sends one grouped email.
- "Up only after down" is checked per page (the up row exists only if the down went out) and per person (only people
  confirmed before the down was sent get the up).
- A paused check's incident also schedules the up (`Monitoring::PauseCheck`), since the rule is "any resolution".
- A down row is not sent when the monitor has left the page meanwhile.
- The confirmation link redirects to a path on the same host, or to the verified custom domain.
- Mail jobs check again that the subscriber is still confirmed, so an unsubscribe between queueing and sending wins.
- Sending limits: each email is one job on the `default` queue. Check the SMTP provider's rate limit at deploy time.
