module Maintenance
  # Moves one check out of maintenance (spec 024): "Not checked yet", due now, period closed.
  # A heartbeat waits for its next ping, as after resume (spec 014). Returns true when the check moved now.
  class EndForCheck
    def initialize(check, now: Time.current)
      @check = check
      @now = now
    end

    def call
      ended = Check.transaction do
        @check.lock!
        next false unless @check.maintenance?

        @check.update_columns(status: "pending", status_changed_at: @now, next_check_at: @check.heartbeat? ? nil : @now)
        @check.maintenances.open.update_all(ended_at: @now, updated_at: @now)
        true
      end
      ActiveRecord.after_all_transactions_commit { Monitoring::BroadcastCheck.new(@check).call } if ended
      ended
    end
  end
end
