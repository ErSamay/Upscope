module Alerting
  # Counts and lists of a storm, for its messages and webhook payloads (spec 020).
  class StormSummary
    LIST_LIMIT = 10

    attr_reader :storm

    def initialize(storm)
      @storm = storm
    end

    def incidents
      @incidents ||= storm.incidents.includes(:check).order(:created_at, :id).to_a
    end

    def total = incidents.size

    def back_up = incidents.count(&:resolved_at)

    def still_down = incidents.reject(&:resolved_at)

    # [[monitor name, cause label], ...] for the first LIST_LIMIT, and how many more there are.
    def listed
      incidents.first(LIST_LIMIT).map { [ it.check.name, cause(it) ] }
    end

    def more = [ total - LIST_LIMIT, 0 ].max

    def monitors
      incidents.map { |incident| { id: incident.check_id, name: incident.check.name, status: incident.resolved_at ? "up" : "down" } }
    end

    private

    def cause(incident)
      incident.cause_message.presence || Monitoring::ErrorCodes.label(incident.cause_code, status_code: incident.status_code)
    end
  end
end
