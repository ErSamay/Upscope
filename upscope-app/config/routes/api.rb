# Public JSON API (spec 030). Controllers live in app/controllers/api/v1/. The URL says monitors (ADR 0001).
namespace :api, defaults: { format: :json } do
  namespace :v1 do
    resources :monitors, controller: "checks", only: %i[index show create update destroy] do
      resource :pause, only: %i[create destroy], module: :checks
      resources :incidents, only: :index, module: :checks
    end
    resources :incidents, only: %i[index show]
    resources :alert_channels, only: %i[index show]
    resources :status_pages, only: %i[index show]
    resource :account, only: :show
  end
end
