module Monitoring
  # Runs one check: checker, then ApplyResult, then (after commit) Monitoring::AfterResult.
  class RunCheck
    def initialize(check)
      @check = check
    end

    def call
      checked_at = Time.current
      outcome = Checkers.for(@check.kind).new(@check).call
      transition = ApplyResult.new(@check, outcome, checked_at).call
      return if transition.nil? # paused or in maintenance meanwhile

      AfterResult.new(@check, transition, outcome).call
      transition
    end
  end
end
