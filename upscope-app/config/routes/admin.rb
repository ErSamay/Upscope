# ActiveAdmin and admin login
devise_for :admin_users, ActiveAdmin::Devise.config
ActiveAdmin.routes(self)

# Preview sent emails in the browser (development only)
mount LetterOpenerWeb::Engine, at: "/letter_opener" if Rails.env.development?
