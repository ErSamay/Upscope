# App user sign up, log in, confirmation, password reset and unlock (spec 002).
# AdminUser login lives in admin.rb and is not changed here.
devise_for :users,
  path: "",
  path_names: { sign_in: "login", sign_out: "logout" },
  skip: [ :registrations ],
  controllers: {
    sessions: "users/sessions",
    passwords: "users/passwords",
    confirmations: "users/confirmations",
    unlocks: "users/unlocks"
  }

# Only new and create for registrations. Account changes come in spec 027.
devise_scope :user do
  get  "signup", to: "users/registrations#new",    as: :new_user_registration
  post "signup", to: "users/registrations#create", as: :user_registration
  # Step two of the login with 2FA (spec 027).
  get  "login/two_factor", to: "users/two_factor_logins#new",    as: :new_user_two_factor_login
  post "login/two_factor", to: "users/two_factor_logins#create", as: :user_two_factor_login
end
