module Users
  class SessionsController < Devise::SessionsController
    include AuthRateLimited

    layout "auth"
    auth_rate_limit to: 10, within: 3.minutes

    protected

    # Straight to /login, so the "logged out" notice is not lost in the / redirect.
    def after_sign_out_path_for(_resource_or_scope)
      new_user_session_path
    end
  end
end
