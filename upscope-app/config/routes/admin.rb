# ActiveAdmin and admin login
devise_for :admin_users, ActiveAdmin::Devise.config

# Jobs dashboard (spec 005). Before ActiveAdmin.routes so /admin does not swallow it.
authenticate :admin_user do
  mount MissionControl::Jobs::Engine, at: "/admin/jobs"
end

ActiveAdmin.routes(self)

# Preview sent emails in the browser (development only)
mount LetterOpenerWeb::Engine, at: "/letter_opener" if Rails.env.development?
