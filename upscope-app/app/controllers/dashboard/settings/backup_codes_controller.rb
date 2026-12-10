module Dashboard
  module Settings
    # New backup codes (spec 027). Needs the password; the old codes stop working.
    class BackupCodesController < BaseController
      def create
        authorize :profile, :update?
        user = Current.user
        return redirect_to(settings_security_path) unless user.two_factor_enabled?
        unless user.valid_password?(params[:password].to_s)
          return redirect_to settings_security_path, alert: t("dashboard.settings.two_factors.destroy.errors.password"), status: :see_other
        end

        @codes = user.generate_otp_backup_codes!
        user.save!(validate: false)
        response.headers["Cache-Control"] = "no-store"
        render "dashboard/settings/two_factors/backup_codes"
      end
    end
  end
end
