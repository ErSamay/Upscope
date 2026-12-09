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
  resources :checks, path: "monitors", except: :show
  resources :incidents, only: %i[index show]
end

# 302, not the default 301: browsers cache a 301, which would loop after log in.
unauthenticated do
  root to: redirect("/login", status: 302)
end
