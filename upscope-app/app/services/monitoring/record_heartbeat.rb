module Monitoring
  # One ping from a heartbeat URL (spec 014): a passed result, and the next deadline at now + interval + grace.
  # While pings keep coming, next_check_at stays in the future and the scheduler never claims the check.
  # Returns the Transition, or nil when the check was paused meanwhile.
  class RecordHeartbeat
    def initialize(check, source_ip: nil, now: Time.current)
      @check = check
      @source_ip = source_ip
      @now = now
    end

    def call
      outcome = Outcome.pass(details: { source_ip: @source_ip }.compact)
      deadline = @now + @check.interval_seconds.seconds + @check.typed_settings.grace_seconds.seconds
      transition = ApplyResult.new(@check, outcome, @now, next_check_at: deadline).call
      AfterResult.new(@check, transition, outcome).call if transition
      transition
    end
  end
end
