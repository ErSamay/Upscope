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
    # Spec 025.
    resources :groups, only: %i[index create update destroy]
    resources :tags, only: %i[index update destroy]
    resource :bulk_grouping, only: :create
    resource :bulk_tagging, only: :create
  end
  resources :checks, path: "monitors" do
    resource :pause, only: %i[create destroy], module: :checks
    resource :heartbeat_token, only: :create, module: :checks
  end
  resources :incidents, only: %i[index show]

  # Status pages (spec 021). The namespace first, so monitor_search is not read as an id.
  namespace :status_pages do
    resource :monitor_search, only: :show
  end
  # Spec 024.
  resources :maintenance_windows, path: "maintenance", except: :show
  resources :status_pages, except: :show do
    resource :domain_verification, only: :create, module: :status_pages
    resources :subscribers, only: %i[index destroy], module: :status_pages
  end

  # Team (spec 026).
  resources :memberships, path: "team", only: %i[index update destroy]
  resources :invitations, only: %i[create destroy] do
    resource :resend, only: :create, module: :invitations
  end
  resource :current_account, only: :update
  resource :leave, only: :create, controller: "leaves"

  # Settings (spec 027).
  namespace :settings do
    resource :profile, only: %i[show update]
    resource :workspace, only: %i[show update destroy]
    resource :security, only: :show
    resource :password, only: :update
    resource :two_factor, only: %i[new create destroy]
    resource :backup_codes, only: :create
    resource :user_deletion, only: :create
    # Spec 028.
    resource :notifications, only: %i[show update]
    # Spec 029.
    resources :sla_policies, path: "sla"
    # Spec 031.
    resource :plan, only: :show
  end
  # Monthly reports (spec 028).
  resources :reports, only: %i[index show], param: :month, constraints: { month: /\d{4}-\d{2}/ }
  get "/settings", to: redirect("/settings/profile", status: 302)

  # Integrations & API (spec 017). Storm protection (spec 020) first, so it is not read as a channel id.
  # API keys and reference (spec 030), before the channel routes for the same reason.
  resources :api_keys, only: %i[create destroy]
  resource :api_reference, only: :show, path: "integrations/api"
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
