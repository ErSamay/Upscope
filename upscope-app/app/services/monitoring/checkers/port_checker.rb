require "socket"

module Monitoring
  module Checkers
    # Opens a TCP connection to the resolved IP and closes it (spec 013). Up when it opens within the timeout.
    # No data is sent. Socket.tcp raises Errno::ETIMEDOUT on connect_timeout in Ruby 3.4; IO::TimeoutError is mapped too.
    class PortChecker
      def initialize(check)
        @check = check
      end

      def call
        ip = TargetGuard.new(@check.target).resolve!
        @details = { resolved_ip: ip.to_s, port: port }
        started = monotonic_now
        Socket.tcp(ip.to_s, port, connect_timeout: @check.timeout_seconds) { nil }
        Outcome.pass(response_time_ms: ((monotonic_now - started) * 1000).round, details: @details)
      rescue Errno::ETIMEDOUT, IO::TimeoutError => error
        failed("timeout", error)
      rescue Errno::ECONNREFUSED, Errno::EHOSTUNREACH, Errno::ENETUNREACH => error
        failed("connection_refused", error)
      rescue Errno::ECONNRESET => error
        failed("connection_reset", error)
      rescue Http::Error::DnsFailure, Http::Error::BlockedTarget => error
        Outcome.fail(error_code: error.code, error_message: error.message)
      end

      private

      def port
        @check.typed_settings.port
      end

      def failed(code, error)
        Outcome.fail(error_code: code, error_message: error.message, details: @details || {})
      end

      def monotonic_now
        Process.clock_gettime(Process::CLOCK_MONOTONIC)
      end
    end
  end
end
