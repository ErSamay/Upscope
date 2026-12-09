module Monitoring
  # Runs one check: checker, then ApplyResult, then (after commit) broadcast and hooks.
  class RunCheck
    def initialize(check)
      @check = check
    end

    def call
      checked_at = Time.current
      outcome = Checkers.for(@check.kind).new(@check).call
      transition = ApplyResult.new(@check, outcome, checked_at).call
      return if transition.nil? # paused or in maintenance meanwhile

      BroadcastCheck.new(@check).call if transition.changed?
      Hooks.after_transition(transition, outcome)
      transition
    end
  end
end
