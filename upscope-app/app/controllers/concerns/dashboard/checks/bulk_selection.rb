module Dashboard
  module Checks
    # Shared by the bulk controllers (spec 009): reads check_ids[], allows at most LIMIT,
    # and loads only checks of the current account.
    module BulkSelection
      extend ActiveSupport::Concern
      include ReturnTo

      LIMIT = 100

      private

      # Yields the selected checks, or redirects with an alert when there are too many.
      def with_selected_checks(action)
        authorize Check, action
        ids = Array(params[:check_ids]).compact_blank
        if ids.size > LIMIT
          redirect_to return_to_path, alert: t("dashboard.checks.bulk.too_many"), status: :see_other
        else
          yield policy_scope(Check).where(id: ids).to_a
        end
      end
    end
  end
end
