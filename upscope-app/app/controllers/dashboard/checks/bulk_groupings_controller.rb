module Dashboard
  module Checks
    # "Move to group" for many monitors (spec 025). A blank group means no group. A group of another account is 404.
    class BulkGroupingsController < BaseController
      include BulkSelection

      def create
        group = params[:check_group_id].presence && Current.account.check_groups.find(params[:check_group_id])
        with_selected_checks(:update?) do |checks|
          count = Check.where(id: checks.map(&:id)).update_all(check_group_id: group&.id, updated_at: Time.current)
          redirect_to return_to_path, notice: t(".success", count: count, group: group&.name || t("dashboard.checks.groups.none")),
                                      status: :see_other
        end
      end
    end
  end
end
