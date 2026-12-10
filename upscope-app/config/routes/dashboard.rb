# Logged-in app. Controllers live in app/controllers/dashboard/.
# Example:
#   namespace :dashboard do
#     resources :checks do
#       resource :pause, only: %i[create destroy], module: :checks
#     end
#   end

authenticated :user do
  root "dashboard/homes#show", as: :authenticated_root
end

# Outside the `authenticated` block, so a logged-out visitor gets a redirect to /login
# (from Dashboard::BaseController), not a 404.
scope module: :dashboard do
  # Before resources :checks, so /monitors/bulk_pause is not read as a monitor id (spec 009)
  namespace :checks, path: "monitors" do
    resource :bulk_pause, only: %i[create destroy]
    resource :bulk_deletion, only: :create
  end
  resources :checks, path: "monitors" do
    resource :pause, only: %i[create destroy], module: :checks
    resource :heartbeat_token, only: :create, module: :checks
  end
  resources :incidents, only: %i[index show]

  # Integrations & API (spec 017). Storm protection (spec 020) first, so it is not read as a channel id.
  resource :storm_protection, only: :update, path: "integrations/storm_protection"
  resources :alert_channels, path: "integrations", except: :show do
    resource :test, only: :create, module: :alert_channels
    resource :telegram_link, only: :create, module: :alert_channels
    resource :signing_secret, only: :create, module: :alert_channels
  end
end

# 302, not the default 301: browsers cache a 301, which would loop after log in.
unauthenticated do
  root to: redirect("/login", status: 302)
end
