module Api
  module V1
    module Checks
      # The incidents of one monitor (spec 030).
      class IncidentsController < BaseController
        def index
          check = Current.account.checks.find(params[:monitor_id])
          @incidents = paginate(check.incidents.recent_first)
          render "api/v1/incidents/index"
        end
      end
    end
  end
end
