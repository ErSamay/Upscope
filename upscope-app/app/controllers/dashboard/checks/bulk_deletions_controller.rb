module Dashboard
  module Checks
    # Delete many monitors (spec 009).
    class BulkDeletionsController < BaseController
      include BulkSelection

      def create
        with_selected_checks(:destroy?) do |checks|
          checks.each { |check| Monitoring::DestroyCheck.new(check).call }
          redirect_to return_to_path, notice: t(".success", count: checks.size), status: :see_other
        end
      end
    end
  end
end
