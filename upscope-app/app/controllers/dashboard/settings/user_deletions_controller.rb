module Dashboard
  module Settings
    # "Delete my user" (spec 027). Only asks for the deletion: the email link confirms it.
    class UserDeletionsController < BaseController
      def create
        authorize :profile, :update?
        result = Accounts::RequestDeletion.new(user: Current.user, password: params[:password]).call
        if result.error
          redirect_to settings_profile_path, alert: t("dashboard.settings.deletion_errors.#{result.error}"), status: :see_other
        else
          redirect_to settings_profile_path, notice: t("dashboard.settings.deletion_requested"), status: :see_other
        end
      end
    end
  end
end
