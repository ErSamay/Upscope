module Api
  module V1
    module Checks
      # Pause and resume a monitor over the API (spec 030).
      class PausesController < BaseController
        before_action { @check = Current.account.checks.find(params[:monitor_id]) }

        def create
          Monitoring::PauseCheck.new(@check).call
          render "api/v1/checks/show"
        end

        def destroy
          Monitoring::ResumeCheck.new(@check).call
          render "api/v1/checks/show"
        end
      end
    end
  end
end
