module Dashboard
  module Settings
    # Notifications: the monthly email report toggle (spec 028).
    class NotificationsController < BaseController
      def show
        authorize :profile
        @user = Current.user
      end

      def update
        authorize :profile
        Current.user.update!(monthly_report_enabled: params.dig(:user, :monthly_report_enabled) == "1")
        redirect_to settings_notifications_path, notice: t(".saved"), status: :see_other
      end
    end
  end
end
