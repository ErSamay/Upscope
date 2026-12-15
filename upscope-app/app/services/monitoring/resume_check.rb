module Monitoring
  # Resumes a paused check (spec 009): pending, due now, pause row closed.
  # Returns true when the check was resumed now, false when it was not paused.
  # Spec 031: the monitor limit counts paused monitors too, so resuming is refused (Plans::LimitReached) while the
  # workspace has more monitors than its plan allows. Plans::ApplyPlanChange resumes within the limit itself.
  class ResumeCheck
    def initialize(check, now: Time.current, enforce_limit: true)
      @check = check
      @now = now
      @enforce_limit = enforce_limit
    end

    def call
      check_plan_limit if @enforce_limit && @check.paused?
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

    private

    def check_plan_limit
      gate = @check.account.plan_gate
      limit = gate.limit(:monitors)
      raise Plans::LimitReached.new(:monitors, I18n.t("plans.limit_reached.resume", count: limit)) if gate.usage.monitors > limit
    end
  end
end
