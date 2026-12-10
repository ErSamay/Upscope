module Users
  class SessionsController < Devise::SessionsController
    include AuthRateLimited

    layout "auth"
    auth_rate_limit to: 10, within: 3.minutes

    # Step one of the two-step login (spec 027). With 2FA on and the right password, nobody is signed in yet:
    # the session remembers who passed step one, and /login/two_factor asks for the code.
    def create
      user = two_factor_user
      return super unless user

      session[:otp_user_id] = user.id
      session[:otp_started_at] = Time.current.to_i
      session[:otp_failures] = 0
      session[:otp_remember_me] = params.dig(:user, :remember_me) == "1"
      redirect_to new_user_two_factor_login_path, status: :see_other
    end

    protected

    # Straight to /login, so the "logged out" notice is not lost in the / redirect.
    def after_sign_out_path_for(_resource_or_scope)
      new_user_session_path
    end

    private

    # Only an active user with 2FA on and the right password. Anything else takes Devise's normal path,
    # which fails as before (and counts the failed attempt for lockable).
    def two_factor_user
      user = User.find_for_database_authentication(email: params.dig(:user, :email).to_s)
      return nil unless user&.two_factor_enabled? && user.active_for_authentication?

      user if user.valid_password?(params.dig(:user, :password).to_s)
    end
  end
end
