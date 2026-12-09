module Users
  class PasswordsController < Devise::PasswordsController
    include AuthRateLimited

    layout "auth"
    auth_rate_limit to: 5, within: 10.minutes
  end
end
