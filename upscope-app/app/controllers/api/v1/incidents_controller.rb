module Api
  module V1
    # Incidents of the workspace (spec 030). Filters: state (open, resolved) and since (ISO 8601).
    class IncidentsController < BaseController
      def index
        scope = Current.account.incidents.recent_first
        scope = scope.ongoing if params[:state] == "open"
        scope = scope.resolved if params[:state] == "resolved"
        if params[:since].present?
          since = Time.iso8601(params[:since].to_s) rescue nil # rubocop:disable Style/RescueModifier
          return render_error(:bad_request) if since.nil?

          scope = scope.where(started_at: since..)
        end
        @incidents = paginate(scope)
      end

      def show
        @incident = Current.account.incidents.find(params[:id])
        @events = @incident.events.order(:occurred_at, :id).to_a
      end
    end
  end
end
