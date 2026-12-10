module Accounts
  # Turns 2FA off (spec 027). Needs the current password and a code from the app or a backup code.
  class DisableTwoFactor
    def initialize(user:, password:, code:)
      @user = user
      @password = password.to_s
      @code = code.to_s.gsub(/\s+/, "")
    end

    # Returns nil on success, else the error: :password or :code.
    def call
      return :password unless @user.valid_password?(@password)
      return :code unless valid_code?

      @user.update!(otp_secret: nil, otp_required_for_login: false, otp_backup_codes: nil,
                    consumed_timestep: nil, two_factor_enabled_at: nil)
      nil
    end

    private

    def valid_code?
      return false if @code.blank?
      return @user.validate_and_consume_otp!(@code) if @code.match?(/\A\d{6}\z/)

      @user.invalidate_otp_backup_code!(@code.downcase)
    end
  end
end
