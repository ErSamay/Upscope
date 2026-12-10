module Users
  # Step two of the login (spec 027): a 6 digit code from the app or a backup code. Signs in only here.
  # The pending state lasts 5 minutes; 5 wrong codes send the visitor back to the login page.
  class TwoFactorLoginsController < ApplicationController
    PENDING_FOR = 5.minutes
    MAX_FAILURES = 5
    TOTP_FORMAT = /\A\d{6}\z/

    layout "auth"

    rate_limit to: 10, within: 5.minutes, only: :create, store: RATE_LIMIT_STORE, with: -> { give_up(:too_many) }
    before_action :set_pending_user

    def new; end

    def create
      if valid_code?
        # Devise's after_set_user hook sets the remember cookie when this flag is on.
        @user.remember_me = session[:otp_remember_me]
        clear_pending
        sign_in(:user, @user)
        redirect_to after_sign_in_path_for(@user), status: :see_other
      else
        session[:otp_failures] = session[:otp_failures].to_i + 1
        return give_up(:too_many) if session[:otp_failures] >= MAX_FAILURES

        flash.now[:alert] = t(".invalid")
        render :new, status: :unprocessable_content
      end
    end

    private

    def set_pending_user
      started = session[:otp_started_at].to_i
      @user = User.find_by(id: session[:otp_user_id]) if started > PENDING_FOR.ago.to_i
      give_up(:expired) unless @user&.two_factor_enabled?
    end

    # A TOTP is 6 digits; anything else is tried as a backup code (each check is a bcrypt compare).
    def valid_code?
      code = params[:code].to_s.gsub(/\s+/, "")
      return false if code.blank?
      return @user.validate_and_consume_otp!(code) if TOTP_FORMAT.match?(code)

      @user.invalidate_otp_backup_code!(code.downcase)
    end

    def give_up(reason)
      clear_pending
      redirect_to new_user_session_path, alert: t("users.two_factor_logins.#{reason}"), status: :see_other
    end

    def clear_pending
      session.delete(:otp_user_id)
      session.delete(:otp_started_at)
      session.delete(:otp_failures)
      session.delete(:otp_remember_me)
    end
  end
end
