module Dashboard
  module Checks
    # Pause and resume many monitors (spec 009). The notice counts only real changes.
    class BulkPausesController < BaseController
      include BulkSelection

      def create
        with_selected_checks(:pause?) do |checks|
          count = checks.count { |check| Monitoring::PauseCheck.new(check).call }
          redirect_to return_to_path, notice: t(".success", count: count), status: :see_other
        end
      end

      def destroy
        with_selected_checks(:resume?) do |checks|
          count = checks.count { |check| Monitoring::ResumeCheck.new(check).call }
          redirect_to return_to_path, notice: t(".success", count: count), status: :see_other
        end
      end
    end
  end
end
