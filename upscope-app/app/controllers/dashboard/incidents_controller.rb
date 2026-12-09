module Dashboard
  # Incidents list with status tabs, and the incident detail page (spec 006).
  class IncidentsController < BaseController
    STATUSES = %w[ongoing resolved].freeze

    def index
      authorize Incident
      @status = params[:status].presence_in(STATUSES)
      scope = policy_scope(Incident).includes(:check).recent_first
      scope = scope.public_send(@status) if @status
      @pagy, @incidents = pagy(:offset, scope, limit: 25)
    end

    def show
      @incident = authorize Current.account.incidents.includes(:check, :events).find(params[:id])
    end
  end
end
