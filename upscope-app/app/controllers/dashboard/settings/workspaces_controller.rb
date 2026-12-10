module Dashboard
  module Settings
    # Workspace name and timezone (owners and admins), and deleting the workspace (owners, spec 027).
    class WorkspacesController < BaseController
      def show
        @account = Current.account
        authorize @account
      end

      def update
        @account = Current.account
        authorize @account
        if @account.update(params.expect(account: %i[name timezone]))
          redirect_to settings_workspace_path, notice: t(".saved"), status: :see_other
        else
          render :show, status: :unprocessable_content
        end
      end

      # Only asks for the deletion: the email link confirms it.
      def destroy
        @account = Current.account
        authorize @account
        result = Accounts::RequestDeletion.new(user: Current.user, account: @account, password: params[:password],
                                               confirm_name: params[:confirm_name]).call
        if result.error
          redirect_to settings_workspace_path, alert: t("dashboard.settings.deletion_errors.#{result.error}"), status: :see_other
        else
          redirect_to settings_workspace_path, notice: t("dashboard.settings.deletion_requested"), status: :see_other
        end
      end
    end
  end
end
