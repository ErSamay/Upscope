# 032: Billing with Stripe

| | |
|---|---|
| **Status** | Ready |
| **Phase** | 6 |
| **Depends on** | 031 |
| **Domain** | Accounts |

## Goal

An owner picks a paid plan and pays with Stripe Checkout, monthly or yearly. Upscope switches the plan when
Stripe confirms the subscription. The owner changes plan, updates the card, cancels and downloads invoices in
the Stripe Customer Portal. Failed payments show a banner and email the owners; if Stripe ends the
subscription, the workspace moves back to Free with the downgrade rules of spec 031.

## Out of scope

- Taxes (Stripe Tax), VAT ids. Decided later. Prices are tax exclusive in v1.
- Usage based billing, extra seats, add-ons. Not in v1.
- Our own invoice pages. The Customer Portal shows invoices.
- Free trials. Not in v1.
- Currencies other than USD. Not in v1.

## Decisions

| Decision | Choice | Why |
|---|---|---|
| Payment page | Stripe Checkout (hosted), `mode: "subscription"` | No card data touches our servers. Stripe handles 3D Secure and SCA |
| Plan changes, cancel, card, invoices | Stripe Customer Portal | Proration, cancel at period end and invoices without our own UI |
| Source of truth | Stripe. We store a copy of the subscription and update it from webhooks | Webhooks can arrive late or out of order, so every event triggers a fresh read of the subscription from Stripe |
| Gem | `stripe` 21.1.0 (latest on RubyGems, 2026-11-19), Ruby >= 3.0 | Official |
| Client style | `Stripe::StripeClient.new(ENV.fetch("STRIPE_SECRET_KEY"))` then `client.v1.<service>` | Recommended style in the gem README. No global `Stripe.api_key` |
| API version | The gem's pinned version, `Stripe::ApiVersion::CURRENT` (`"2026-11-18.endive"` in 21.1.0) | Create the webhook endpoint in Stripe with the same version, so event payloads match |
| Webhook events | Snapshot events (classic `v1` events) | `Stripe::Webhook.construct_event` raises `ArgumentError` for thin `v2` events. We re-read the subscription anyway |

Verified from the gem source at tag v21.1.0: `StripeClient.new(api_key)`, `v1_services.rb` has `checkout`,
`billing_portal`, `customers`, `subscriptions`; `Checkout::SessionService#create(params = {}, opts = {})`,
`BillingPortal::SessionService#create(params = {}, opts = {})`;
`Stripe::Webhook.construct_event(payload, sig_header, secret, tolerance: 300)` raises `Stripe::SignatureVerificationError`.
**Before coding, the agent confirms in the installed gem** (`vendor/bundle/.../stripe-21.1.0/lib`): the `sessions` accessor on
`CheckoutService` and `BillingPortalService`, `CustomerService#create`, `SubscriptionService#retrieve` and `#cancel`,
the `idempotency_key` request option name, and the test helpers for webhook signatures
(`Stripe::Webhook::Signature.compute_signature` and `generate_header`). Write what was found in Implementation notes.

## User flow

### Subscribe

1. Owner opens `/settings/plan` (spec 031). Each paid plan has "Choose Starter" with a Monthly or Yearly toggle (yearly shows "Save 20%").
2. Click: `POST /settings/billing/checkout` with `plan` and `interval`. Redirect (303) to the Stripe Checkout URL.
3. The owner pays. Stripe sends them to `/settings/billing?checkout=success`. The page says "Payment received. Your plan updates in a few seconds." and refreshes itself with a Turbo morph every 3 seconds, up to 10 times, until the plan changed.
4. The webhook arrives, the subscription is synced, `Plans::ChangePlan` runs. Owners get "You are now on Team."
5. Cancel on Checkout returns to `/settings/plan` with "Checkout canceled. Nothing was charged."

### Manage

1. `/settings/billing` (owner only): current plan, interval, next renewal date and amount, status, "Manage billing" button.
2. "Manage billing": `POST /settings/billing/portal`, redirect to the portal session URL. The portal return URL is `/settings/billing`.
3. In the portal the owner switches plan, updates the card, cancels (at period end) or downloads invoices. Webhooks bring the changes back.

### Payment fails

1. Stripe sends `invoice.payment_failed`. The subscription becomes `past_due`. The plan stays.
2. Every page shows a banner to owners: "Your last payment failed. Update your card to keep {plan}." with "Manage billing". Owners get one email per failed invoice.
3. Stripe retries according to the Stripe dashboard settings (Smart Retries). If it gives up, the subscription becomes `canceled` or `unpaid`. We move the workspace to Free.

## Pages and UI

### Routes

```ruby
namespace :settings do
  resource :billing, only: :show, controller: "billing" do
    resource :checkout, only: :create, module: :billing
    resource :portal, only: :create, module: :billing
  end
end
```

In the existing `config/routes/webhooks.rb`:

```ruby
post "/webhooks/stripe", to: "webhooks/stripe#create", as: :stripe_webhook
```

| Method | Path | Controller#action | Result |
|---|---|---|---|
| GET | `/settings/billing` | `Dashboard::Settings::BillingController#show` | Billing page |
| POST | `/settings/billing/checkout` | `Dashboard::Settings::Billing::CheckoutsController#create` | Redirect to Checkout |
| POST | `/settings/billing/portal` | `Dashboard::Settings::Billing::PortalsController#create` | Redirect to the portal |
| POST | `/webhooks/stripe` | `Webhooks::StripeController#create` | 200 on accepted, 400 on bad signature |

Redirects to Stripe use `redirect_to url, allow_other_host: true, status: :see_other`, and only for URLs returned by the Stripe API.

Settings menu: "Billing" item (owner only) after "Plan". Spec 031's "Contact us" buttons become checkout buttons.

### Copy

`config/locales/en/billing.en.yml`: page texts, statuses (`active` "Active", `past_due` "Payment failed", `canceled` "Canceled", `trialing`, `incomplete` "Waiting for payment"), banner, emails.

## Data

### Tables

`accounts` new column: `stripe_customer_id string`, unique partial index where not null.

`billing_subscriptions`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| `id` | bigint | no | | PK |
| `account_id` | bigint | no | | FK, `on_delete: :cascade`, **unique** (one current subscription per account) |
| `stripe_subscription_id` | string | no | | Unique |
| `stripe_price_id` | string | no | | |
| `plan_key` | string | no | | From the price mapping |
| `interval` | string | no | | `month`, `year` |
| `status` | string | no | | Stripe status: `incomplete`, `incomplete_expired`, `trialing`, `active`, `past_due`, `canceled`, `unpaid`, `paused` |
| `current_period_end` | timestamptz | yes | | |
| `cancel_at_period_end` | boolean | no | `false` | |
| `canceled_at` | timestamptz | yes | | |
| `stripe_updated_at` | timestamptz | no | | Time of the Stripe read that produced this row. Older reads never overwrite newer ones |
| `created_at`, `updated_at` | timestamptz | no | | |

`billing_events` (webhook log, idempotency)

| Column | Type | Null | Notes |
|---|---|---|---|
| `id` | bigint | no | PK |
| `stripe_event_id` | string | no | Unique |
| `event_type` | string | no | |
| `account_id` | bigint | yes | FK nullify. Filled when known |
| `payload` | jsonb | no | The verified event JSON |
| `processed_at` | timestamptz | yes | |
| `error_message` | string | yes | Last processing error |
| `created_at` | timestamptz | no | |

Kept 1 year (spec 033).

### Migrations

1. `AddStripeCustomerIdToAccounts` (column, then index `algorithm: :concurrently` in its own migration with `disable_ddl_transaction!`, the `strong_migrations` safe pattern).
2. `CreateBillingSubscriptions`.
3. `CreateBillingEvents`.

### Price mapping

ENV holds Stripe price ids, one per plan and interval:
`STRIPE_PRICE_STARTER_MONTH`, `STRIPE_PRICE_STARTER_YEAR`, `STRIPE_PRICE_TEAM_MONTH`, `STRIPE_PRICE_TEAM_YEAR`,
`STRIPE_PRICE_BUSINESS_MONTH`, `STRIPE_PRICE_BUSINESS_YEAR`. `Billing::Prices` maps both ways and raises
`KeyError` for an unknown price id. Add all keys, plus `STRIPE_SECRET_KEY` and `STRIPE_WEBHOOK_SECRET`, to `.env.example` with empty values.

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Billing::Client` | `app/services/billing/client.rb` | Memoized `Stripe::StripeClient`. The only place that reads `STRIPE_SECRET_KEY` |
| `Billing::Prices` | `app/models/billing/prices.rb` | Plan and interval to price id and back |
| `Billing::EnsureCustomer` | `app/services/billing/ensure_customer.rb` | Creates the Stripe customer once, idempotency key `customer-account-#{account.id}`, metadata `account_id`. Saves `stripe_customer_id` under `account.lock!` |
| `Billing::StartCheckout` | `app/services/billing/start_checkout.rb` | Creates the Checkout Session, returns its URL |
| `Billing::OpenPortal` | `app/services/billing/open_portal.rb` | Creates a portal session, returns its URL |
| `Webhooks::StripeController` | `app/controllers/webhooks/stripe_controller.rb` | `< ActionController::API`. Verifies, stores, enqueues |
| `Billing::ProcessEventJob` | `app/jobs/billing/process_event_job.rb` | `default` queue. Dispatches by type. `retry_on Stripe::StripeError, wait: :polynomially_longer, attempts: 8` (check the error base class name in the gem) |
| `Billing::SyncSubscription` | `app/services/billing/sync_subscription.rb` | Re-reads the subscription from Stripe and updates the row and the plan |
| `Billing::CancelForDeletion` | `app/services/billing/cancel_for_deletion.rb` | Cancels the subscription now when a workspace is deleted |
| `BillingMailer` | `app/mailers/billing_mailer.rb` | `plan_changed`, `payment_failed`, `subscription_ended` |
| `BillingPolicy` | `app/policies/billing_policy.rb` | Owner only |

### `Billing::StartCheckout`

1. Refuse if the account has a subscription with status `active`, `trialing` or `past_due`: send the owner to the portal instead ("You already have a subscription. Change it in Manage billing.").
2. `EnsureCustomer`.
3. `client.v1.checkout.sessions.create({ mode: "subscription", customer:, client_reference_id: account.id.to_s, line_items: [{ price:, quantity: 1 }], success_url:, cancel_url:, allow_promotion_codes: true, subscription_data: { metadata: { account_id: account.id.to_s } } }, { idempotency_key: "checkout-#{account.id}-#{price}-#{SecureRandom.uuid}" })`.
4. Return `session.url`.

### `Webhooks::StripeController#create`

1. `payload = request.raw_post`. `sig = request.headers["Stripe-Signature"]`.
2. `event = Stripe::Webhook.construct_event(payload, sig, ENV.fetch("STRIPE_WEBHOOK_SECRET"))`. Rescue `Stripe::SignatureVerificationError`, `JSON::ParserError` and `ArgumentError` (thin event): 400, nothing stored.
3. `BillingEvent.insert({ stripe_event_id: event.id, event_type: event.type, payload: JSON.parse(payload), created_at: now }, unique_by: :stripe_event_id, returning: :id)`. If nothing was inserted (duplicate delivery): 200 and stop.
4. Enqueue `Billing::ProcessEventJob.perform_later(billing_event_id)`. Return 200 at once. Stripe expects a fast 2xx.

Rate limit: `rate_limit to: 300, within: 1.minute` by IP. No CSRF (API controller).

### `Billing::ProcessEventJob`

| Event type | Action |
|---|---|
| `checkout.session.completed` | Account from `client_reference_id`. `SyncSubscription` with the session's `subscription` id |
| `customer.subscription.created`, `customer.subscription.updated`, `customer.subscription.deleted`, `customer.subscription.paused`, `customer.subscription.resumed` | `SyncSubscription` with the subscription id |
| `invoice.paid` | `SyncSubscription` for the invoice's subscription |
| `invoice.payment_failed` | `SyncSubscription`, then `BillingMailer.payment_failed` once per invoice id (stored in the event row) |
| Other types | Mark processed, ignore |

Account lookup order: `metadata.account_id` of the subscription, then `accounts.stripe_customer_id`. Not found: store the error, do not raise (nothing to retry).
On success set `processed_at`.

### `Billing::SyncSubscription`

1. `sub = client.v1.subscriptions.retrieve(id)`. The event payload is never trusted for state: it may be stale.
2. Under `account.lock!`: upsert the `billing_subscriptions` row only if `account.billing_subscription` is nil, has the same `stripe_subscription_id`, or the old one is `canceled`/`incomplete_expired`.
3. Map the price with `Billing::Prices`. Status to plan:

   | Stripe status | Workspace plan |
   |---|---|
   | `active`, `trialing`, `past_due` | The mapped plan |
   | `incomplete` | Unchanged (payment not done yet) |
   | `canceled`, `unpaid`, `incomplete_expired`, `paused` | `free` |

4. If the plan differs from `account.plan_key`: `Plans::ChangePlan` (spec 031 downgrade and upgrade rules). Mail after commit.

`current_period_end`: read it from the subscription item (`sub.items.data.first.current_period_end`). In recent API versions the period fields live on subscription items. The agent confirms the field location in the API reference for the pinned version and notes it.

### Account deletion (spec 027 change)

`Accounts::DestroyAccountJob` calls `Billing::CancelForDeletion` first: `client.v1.subscriptions.cancel(id)` when a live subscription exists. A Stripe error stops the deletion and the job retries. The Stripe customer is kept (invoices stay for the business's records).

## Edge cases

| Case | Expected behavior |
|---|---|
| Same event delivered twice | Unique `stripe_event_id`: second is a 200 no-op |
| `subscription.updated` arrives before `checkout.session.completed` | Both re-read Stripe. Final state is the same |
| Old event processed after a newer one | `SyncSubscription` reads current state from Stripe, so order does not matter |
| Owner double-clicks "Choose Team" | Two Checkout Sessions, only the paid one creates a subscription. Step 1 blocks a second subscription after the first is live |
| Two live subscriptions for one customer (made in the Stripe dashboard by hand) | Step 2 keeps the first. The event row stores "second live subscription ignored". Admin panel (spec 036) lists such events |
| Price id not in ENV mapping | Event error "unknown price", plan unchanged, visible in admin |
| Webhook with a bad signature | 400. Nothing stored |
| Stripe API down during checkout | Flash "Payment provider unavailable. Try again in a minute." |
| Downgrade in the portal | Stripe applies it (now or at period end, per portal settings). The `updated` event moves the plan when the price changes |
| Admin set plan by hand (spec 036) and a webhook arrives | Stripe wins: the subscription decides the plan. Admin overrides apply only to accounts without a live subscription |

## Security

- No card data in our app. Checkout and the portal are on Stripe's domains.
- Webhook signature verified with the endpoint secret and a 300 second tolerance. Raw body used, never re-serialized JSON.
- Only owners reach checkout and the portal. Members and admins get 404 for billing routes (policy plus scope).
- Redirects to other hosts only for URLs returned by the Stripe API.
- `STRIPE_SECRET_KEY` only in ENV, read only by `Billing::Client`. Never logged. Add `stripe` keys to `filter_parameters`.

## Local development

The user (not the agent) runs Stripe in test mode:

1. Create test-mode products and prices in the Stripe dashboard. Put their ids and `sk_test_...` in `upscope-app/.env`.
2. Configure the Customer Portal in the dashboard: allow plan switching between the 6 prices, cancel at period end, update payment method, invoice history.
3. Install the Stripe CLI and run `stripe listen --forward-to localhost:3000/webhooks/stripe`. Put the printed `whsec_...` in `.env`.
4. Pay with the Stripe test card `4242 4242 4242 4242`.

`docs/deploy/stripe.md` (written in task 6) lists the production steps: live prices, portal settings, webhook endpoint with the pinned API version and the event list above.

## Tests

No real Stripe calls. `webmock` stubs `https://api.stripe.com`.

| Spec file | What it proves |
|---|---|
| `spec/models/billing/prices_spec.rb` | Both directions, unknown id raises, catalog display prices exist for every mapped plan |
| `spec/services/billing/ensure_customer_spec.rb` | Creates once, idempotency key sent, reuses the id |
| `spec/services/billing/start_checkout_spec.rb` | Request body, blocks a second subscription |
| `spec/requests/webhooks/stripe_spec.rb` | Valid signature 200 and stores, duplicate 200 no-op, bad signature 400, stale timestamp 400, thin event 400 |
| `spec/jobs/billing/process_event_job_spec.rb` | Each event type, unknown account stored as error |
| `spec/services/billing/sync_subscription_spec.rb` | Status to plan table, stale event safe, second subscription ignored, `ChangePlan` called |
| `spec/requests/dashboard/settings/billing_spec.rb` | Owner only, redirects to stubbed URLs with 303 |
| `spec/jobs/accounts/destroy_account_job_spec.rb` | Extend: cancels the subscription first, retries on Stripe error |
| `spec/system/billing_spec.rb` | Plan page buttons post to checkout (stubbed URL), past due banner shows for owners |

## Done when

- [ ] Every task below is complete.
- [ ] In test mode, the user can subscribe, see the plan change, open the portal, cancel and see the plan return to Free.
- [ ] All tests listed above exist and pass.
- [ ] `bin/rubocop`, `bin/brakeman`, `bin/bundler-audit` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. Add `stripe` 21.1.0. Confirm the APIs listed in "Decisions" in the installed source. Migrations and models. Specs.
2. `Client`, `Prices`, `EnsureCustomer`, `StartCheckout`, `OpenPortal`. Specs.
3. Webhook controller, `BillingEvent`, `ProcessEventJob`, `SyncSubscription`. Specs.
4. Billing page, plan page buttons, past due banner, mailer. Specs.
5. Account deletion change. Spec.
6. `docs/deploy/stripe.md`. System spec.

## Open questions

None.

## Implementation notes

None yet.
