module Dashboard
  module Checks
    # Pause and resume one monitor (spec 009).
    class PausesController < BaseController
      include ReturnTo

      before_action :set_check

      def create
        authorize @check, :pause?
        Monitoring::PauseCheck.new(@check).call
        redirect_to return_to_path, notice: t(".success"), status: :see_other
      end

      def destroy
        authorize @check, :resume?
        Monitoring::ResumeCheck.new(@check).call
        redirect_to return_to_path, notice: t(".success"), status: :see_other
      end

      private

      def set_check
        @check = Current.account.checks.find(params[:check_id])
      end
    end
  end
end
