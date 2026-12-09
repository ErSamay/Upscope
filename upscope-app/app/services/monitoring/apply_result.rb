module Monitoring
  # Stores one outcome and moves the check status, in one transaction (spec 000 section 7.4).
  # Returns a Monitoring::Transition, or nil when the check was paused or in maintenance meanwhile.
  # Broadcasts and hooks run after the commit, in Monitoring::RunCheck. Never in here.
  class ApplyResult
    ERROR_MESSAGE_LIMIT = 500

    # next_check_at overrides the normal schedule. RecordHeartbeat uses it for the next deadline (spec 014).
    def initialize(check, outcome, checked_at, next_check_at: nil)
      @check = check
      @outcome = outcome
      @checked_at = checked_at
      @next_check_at = next_check_at
    end

    def call
      Check.transaction do
        @check.lock!
        next nil if @check.paused? || @check.maintenance?

        insert_result
        record_certificate
        RecordStats.new(@check, @outcome, @checked_at).call
        move_status
      end
    end

    private

    def insert_result
      CheckResult.insert!({
        check_id: @check.id, checked_at: @checked_at, passed: @outcome.passed,
        response_time_ms: @outcome.response_time_ms, status_code: @outcome.status_code,
        error_code: @outcome.error_code, error_message: @outcome.error_message&.truncate(ERROR_MESSAGE_LIMIT),
        details: @outcome.details || {}
      })
    end

    def record_certificate
      certificate = (@outcome.details || {})[:certificate]
      RecordCertificate.new(@check, certificate, @checked_at).call if certificate
    end

    def move_status
      from = @check.status
      first_failure_before = @check.first_failure_at
      state = StatusMachine.next(status: from, consecutive_failures: @check.consecutive_failures, passed: @outcome.passed)

      @check.update_columns(changes_for(state, from))
      Transition.new(check_id: @check.id, from: from, to: state[:status], at: @checked_at,
                     first_failure_at: @outcome.passed ? first_failure_before : @check.first_failure_at)
    end

    # update_columns skips validations and callbacks on purpose: these are system columns.
    def changes_for(state, from)
      changes = { status: state[:status], consecutive_failures: state[:consecutive_failures], first_failure_at: first_failure_at }
      # For a heartbeat, "last checked" means the last ping, so an overdue run does not move it (spec 014).
      unless @check.heartbeat? && !@outcome.passed
        changes.merge!(last_checked_at: @checked_at, last_response_time_ms: @outcome.response_time_ms)
      end
      changes[:status_changed_at] = @checked_at if state[:status] != from
      changes[:next_check_at] = verify_time if state[:verify]
      changes[:next_check_at] = @next_check_at if @next_check_at
      changes
    end

    def first_failure_at
      return nil if @outcome.passed

      @check.consecutive_failures.zero? ? @checked_at : (@check.first_failure_at || @checked_at)
    end

    def verify_time
      [ @check.next_check_at, @checked_at + StatusMachine::VERIFY_DELAY ].compact.min
    end
  end
end
