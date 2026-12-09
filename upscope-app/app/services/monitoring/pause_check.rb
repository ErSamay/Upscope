module Monitoring
  # Pauses a check (spec 009): no runs, open pause row, and an open incident resolves as "paused"
  # without an up alert. Returns true when the check was paused now, false when it already was.
  class PauseCheck
    def initialize(check, now: Time.current)
      @check = check
      @now = now
    end

    def call
      paused = Check.transaction do
        @check.lock!
        next false if @check.paused?

        @check.update_columns(status: "paused", status_changed_at: @now, consecutive_failures: 0, first_failure_at: nil)
        @check.pauses.create!(started_at: @now)
        true
      end
      ActiveRecord.after_all_transactions_commit { after_commit } if paused
      paused
    end

    private

    # ResolveIncident is a no-op without an open incident. The hooks are not called, so no up alert goes out.
    def after_commit
      Incidents::ResolveIncident.new(check_id: @check.id, at: @now, resolution: :paused).call
      BroadcastCheck.new(@check).call
    end
  end
end
