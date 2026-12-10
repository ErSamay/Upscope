module Dashboard
  # Incidents list with status tabs, and the incident detail page (spec 006).
  class IncidentsController < BaseController
    STATUSES = %w[ongoing resolved].freeze

    def index
      authorize Incident
      @status = params[:status].presence_in(STATUSES)
      scope = policy_scope(Incident).includes(:check).recent_first
      scope = scope.public_send(@status) if @status
      # One monitor's incidents (spec 008). The scope is already this account's, so a foreign id finds nothing.
      @check_id = params[:check_id].presence
      scope = scope.where(check_id: @check_id) if @check_id
      # One alert storm's incidents (spec 020).
      @storm_id = params[:storm_id].presence
      scope = scope.where(alert_storm_id: @storm_id) if @storm_id
      @pagy, @incidents = pagy(:offset, scope, limit: 25)
    end

    def show
      @incident = authorize Current.account.incidents.includes(:check, :events).find(params[:id])
    end
  end
end
