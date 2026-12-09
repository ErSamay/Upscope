module Monitoring
  module Checkers
    # One ICMP echo to the resolved IP (spec 012). Up when one reply comes back within the timeout.
    class PingChecker
      def initialize(check, runner: Ping::Runner.new)
        @check = check
        @runner = runner
      end

      def call
        ip = TargetGuard.new(@check.target).resolve!
        details = { resolved_ip: ip.to_s }
        result = @runner.call(Ping::Command.new(ip, timeout: @check.timeout_seconds).argv, timeout: @check.timeout_seconds)
        return no_reply(details) if result == :timeout || result[:exit_status] != 0

        Outcome.pass(response_time_ms: round_trip(result), details: details)
      rescue Http::Error::DnsFailure, Http::Error::BlockedTarget => error
        Outcome.fail(error_code: error.code, error_message: error.message)
      end

      private

      def no_reply(details)
        Outcome.fail(error_code: "no_ping_reply", error_message: ErrorCodes.label("no_ping_reply"), details: details)
      end

      def round_trip(result)
        Ping::Parser.round_trip_ms(result[:output]).tap do |ms|
          Rails.logger.warn("[ping] check #{@check.id}: reply without a time in #{result[:output].inspect}") if ms.nil?
        end
      end
    end
  end
end
