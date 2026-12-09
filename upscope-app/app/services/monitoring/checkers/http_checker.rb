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
        response = fetch
        response.is_a?(Outcome) ? response : outcome_for(response)
      end

      # The Http::Response, or a failed Outcome when the request itself failed. Used by KeywordChecker too.
      def fetch
        Http::Client.new(@check.target, timeout: @check.timeout_seconds).call
      rescue Http::Error => error
        Outcome.fail(error_code: error.code, error_message: error.message)
      end

      # Status 200 to 399 passes.
      def outcome_for(response)
        details = { resolved_ip: response.resolved_ip, redirects: response.redirects, final_url: response.final_url }
        timing = { response_time_ms: response.elapsed_ms, status_code: response.status, details: details }
        return Outcome.pass(**timing) if PASSING.cover?(response.status)

        Outcome.fail(error_code: "unexpected_status", error_message: "HTTP #{response.status}", **timing)
      end
    end
  end
end
