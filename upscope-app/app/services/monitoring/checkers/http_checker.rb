module Monitoring
  module Checkers
    # GET the target. 200 to 399 passes. Client errors become failed outcomes with their error code.
    # Any other error is a bug in our code and fails the job loudly (spec 000 section 7.3).
    class HttpChecker
      PASSING = (200..399)

      def initialize(check)
        @check = check
      end

      def call
        response = Http::Client.new(@check.target, timeout: @check.timeout_seconds).call
        outcome_for(response)
      rescue Http::Error => error
        Outcome.fail(error_code: error.code, error_message: error.message)
      end

      private

      def outcome_for(response)
        details = { resolved_ip: response.resolved_ip, redirects: response.redirects, final_url: response.final_url }
        timing = { response_time_ms: response.elapsed_ms, status_code: response.status, details: details }
        return Outcome.pass(**timing) if PASSING.cover?(response.status)

        Outcome.fail(error_code: "unexpected_status", error_message: "HTTP #{response.status}", **timing)
      end
    end
  end
end
