module Dashboard
  module Checks
    # "Regenerate URL" for a heartbeat monitor (spec 014). The old URL stops working at once.
    class HeartbeatTokensController < BaseController
      def create
        check = authorize Current.account.checks.heartbeat.find(params[:check_id]), :update?
        check.update!(heartbeat_token: Check.generate_heartbeat_token)
        redirect_to edit_check_path(check), notice: t(".success"), status: :see_other
      end
    end
  end
end
