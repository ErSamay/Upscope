module Monitoring
  # Resumes a paused check (spec 009): pending, due now, pause row closed.
  # Returns true when the check was resumed now, false when it was not paused.
  class ResumeCheck
    def initialize(check, now: Time.current)
      @check = check
      @now = now
    end

    def call
      resumed = Check.transaction do
        @check.lock!
        next false unless @check.paused?

        # A heartbeat waits for its next ping instead of running at once (spec 014).
        @check.update_columns(status: "pending", status_changed_at: @now, next_check_at: @check.heartbeat? ? nil : @now)
        @check.pauses.open.update_all(ended_at: @now, updated_at: @now)
        true
      end
      ActiveRecord.after_all_transactions_commit { BroadcastCheck.new(@check).call } if resumed
      resumed
    end
  end
end
