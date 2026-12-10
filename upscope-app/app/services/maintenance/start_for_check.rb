module Maintenance
  # Moves one check into maintenance (spec 024): no runs, failure counters reset, an open maintenance period.
  # An open incident resolves as "maintenance" with no up alert, as with pause (spec 009).
  # A paused check stays paused: pause wins. Returns true when the check moved now.
  class StartForCheck
    def initialize(check, window_id: nil, now: Time.current)
      @check = check
      @window_id = window_id
      @now = now
    end

    def call
      started = Check.transaction do
        @check.lock!
        next false if @check.paused? || @check.maintenance?

        @check.update_columns(status: "maintenance", status_changed_at: @now, consecutive_failures: 0, first_failure_at: nil)
        @check.maintenances.create!(maintenance_window_id: @window_id, started_at: @now)
        true
      end
      ActiveRecord.after_all_transactions_commit { after_commit } if started
      started
    end

    private

    def after_commit
      incident = Incidents::ResolveIncident.new(check_id: @check.id, at: @now, resolution: :maintenance).call
      # Status page subscribers who got "down" hear it is over, whatever the resolution (spec 023).
      StatusPages::ScheduleSubscriberNotifications.new(incident, :up).call if incident
      Monitoring::BroadcastCheck.new(@check).call
    end
  end
end
