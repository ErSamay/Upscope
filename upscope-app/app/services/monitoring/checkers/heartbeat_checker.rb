module Monitoring
  module Checkers
    # Runs only when a heartbeat is overdue (the scheduler claimed it), so it always fails (spec 014).
    class HeartbeatChecker
      def initialize(check)
        @check = check
      end

      def call
        message = I18n.t("monitoring.heartbeat_expected", interval: ::Checks::IntervalLabel.duration(@check.interval_seconds),
                                                          grace: ::Checks::IntervalLabel.duration(@check.typed_settings.grace_seconds))
        Outcome.fail(error_code: "no_heartbeat", error_message: message)
      end
    end
  end
end
