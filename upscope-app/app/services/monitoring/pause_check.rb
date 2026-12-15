module Monitoring
  # Pauses a check (spec 009): no runs, open pause row, and an open incident resolves as "paused"
  # without an up alert. Returns true when the check was paused now, false when it already was.
  class PauseCheck
    def initialize(check, now: Time.current, reason: "user")
      @check = check
      @now = now
      @reason = reason
    end

    def call
      paused = Check.transaction do
        @check.lock!
        next false if @check.paused?

        @check.update_columns(status: "paused", status_changed_at: @now, consecutive_failures: 0, first_failure_at: nil)
        @check.pauses.create!(started_at: @now, reason: @reason)
        # Pausing a check in maintenance ends its maintenance period (spec 024).
        @check.maintenances.open.update_all(ended_at: @now, updated_at: @now)
        true
      end
      ActiveRecord.after_all_transactions_commit { after_commit } if paused
      paused
    end

    private

    # ResolveIncident is a no-op without an open incident. The hooks are not called, so no up alert goes out.
    def after_commit
      incident = Incidents::ResolveIncident.new(check_id: @check.id, at: @now, resolution: :paused).call
      # Subscribers who got "down" hear it is over, whatever the resolution (spec 023).
      StatusPages::ScheduleSubscriberNotifications.new(incident, :up).call if incident
      BroadcastCheck.new(@check).call
    end
  end
end
