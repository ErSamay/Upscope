# Routes are split by area. Each file lives in config/routes/.
# Add new routes to the matching file, not here.
Rails.application.routes.draw do
  draw :system     # Health check
  draw :public     # Public status pages. Before the rest: custom domains (spec 022) reach only these
  draw :admin      # ActiveAdmin, admin login, dev tools
  draw :auth       # User sign up, log in, password reset
  draw :dashboard  # Logged-in app
  draw :api        # JSON API
  draw :webhooks   # Heartbeat pings and incoming webhooks
  draw :dev        # Developer tools (development and test only)

  # Defines the root path route ("/")
  # root "posts#index"
end
