module Accounts
  # Turns 2FA on once the user proves the app works with a code for the pending secret (spec 027).
  # Returns the 10 backup codes to show once, or nil when the code is wrong.
  class EnableTwoFactor
    def initialize(user:, secret:, code:)
      @user = user
      @secret = secret
      @code = code.to_s.gsub(/\s+/, "")
    end

    def call
      return nil if @user.two_factor_enabled? || @secret.blank?
      return nil unless @user.validate_and_consume_otp!(@code, otp_secret: @secret)

      codes = @user.generate_otp_backup_codes!
      @user.update!(otp_secret: @secret, otp_required_for_login: true, two_factor_enabled_at: Time.current)
      codes
    end
  end
end
