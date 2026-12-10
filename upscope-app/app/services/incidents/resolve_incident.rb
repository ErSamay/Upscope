module Incidents
  # Closes the open incident of a check and adds the "resolved" event (spec 006).
  # Returns nil when there is no open incident, so it is safe to repeat.
  class ResolveIncident
    RESOLUTIONS = %w[recovered paused maintenance].freeze

    def initialize(check_id:, at:, resolution:)
      raise ArgumentError, "Unknown resolution: #{resolution}" unless RESOLUTIONS.include?(resolution.to_s)

      @check_id = check_id
      @at = at
      @resolution = resolution.to_s
    end

    def call
      incident = Incident.transaction do
        open_incident = Incident.ongoing.lock.find_by(check_id: @check_id)
        open_incident && resolve(open_incident)
      end
      return nil if incident.nil?

      ActiveRecord.after_all_transactions_commit { BroadcastIncident.new(incident).call }
      incident
    end

    private

    def resolve(incident)
      # Clock skew must not break the incidents_resolved_after_started constraint
      incident.update!(resolved_at: [ @at, incident.started_at ].max, resolution: @resolution)
      incident.events.create!(kind: :resolved, occurred_at: incident.resolved_at,
                              data: { duration_seconds: incident.duration_seconds, resolution: @resolution })
      incident
    end
  end
end
