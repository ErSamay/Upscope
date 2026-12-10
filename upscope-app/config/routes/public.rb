# Public pages with no login. Controllers live in app/controllers/public/.
# Drawn right after the health check (config/routes.rb), so a customer's domain reaches only these routes.

scope module: :public do
  # Spec 022. On a verified custom domain only "/", "/access" and "/subscriptions" (spec 023) exist; every other path is not found,
  # except Active Storage files (logos), whose routes come after the app's.
  constraints(CustomDomainConstraint.new) do
    get "/", to: "status_pages#show", as: :custom_domain_status_page
    post "/access", to: "status_page_accesses#create", as: :custom_domain_status_page_access
    post "/subscriptions", to: "status_page_subscriptions#create", as: :custom_domain_status_page_subscriptions
  end
  # Its own constraint object: a `constraints:` option inside the block above would replace the block's, not add to it.
  match "*path", to: "status_pages#not_found", via: :all, format: false,
                 constraints: CustomDomainConstraint.new(except_prefix: "/rails/active_storage/")

  # Spec 021. The constraint rejects odd paths before any query.
  slug = /[a-z0-9](?:[a-z0-9-]{1,48}[a-z0-9])?/
  get "/status/:slug", to: "status_pages#show", as: :public_status_page, constraints: { slug: slug }
  post "/status/:slug/access", to: "status_page_accesses#create", as: :public_status_page_access, constraints: { slug: slug }
  post "/status/:slug/subscriptions", to: "status_page_subscriptions#create", as: :public_status_page_subscriptions,
                                      constraints: { slug: slug }

  # Spec 023. Email links always use APP_HOST, so these have no custom domain variant.
  get "/subscriptions/:token/confirmation", to: "subscription_confirmations#show", as: :subscription_confirmation
  get "/subscriptions/:token/unsubscribe", to: "subscription_cancellations#new", as: :new_subscription_cancellation
  post "/subscriptions/:token/unsubscribe", to: "subscription_cancellations#create", as: :subscription_cancellation
end

# Caddy's on-demand TLS check (spec 022).
get "/internal/tls/allowed", to: "internal/tls_permissions#show"
