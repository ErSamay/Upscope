module Monitoring
  module Checkers
    # GET the target. 200 to 399 passes. Client errors become failed outcomes with their error code.
    # Any other error is a bug in our code and fails the job loudly (spec 000 section 7.3).
    class HttpChecker
      def initialize(check)
        @check = check
      end

      def call
        response = fetch
        response.is_a?(Outcome) ? response : check_slow(outcome_for(response))
      end

      # The Http::Response, or a failed Outcome when the request itself failed. Used by KeywordChecker too.
      def fetch
        Http::Client.new(@check.target, timeout: @check.timeout_seconds, **request_options).call
      rescue Http::Error => error
        Outcome.fail(error_code: error.code, error_message: error.message)
      end

      # After a pass (and the keyword rule, for keyword checks): slower than the threshold fails (spec 016).
      def check_slow(outcome)
        limit = settings.slow_threshold_ms
        return outcome unless outcome.passed? && limit && outcome.response_time_ms.to_i > limit

        message = I18n.t("monitoring.slow_message", elapsed: seconds(outcome.response_time_ms), limit: seconds(limit))
        Outcome.fail(error_code: "slow_response", error_message: message, response_time_ms: outcome.response_time_ms,
                     status_code: outcome.status_code, details: outcome.details)
      end

      # The check's up status codes pass (200 to 399 by default, spec 016).
      def outcome_for(response)
        details = { resolved_ip: response.resolved_ip, redirects: response.redirects, final_url: response.final_url,
                    certificate: response.certificate&.to_details }.compact
        timing = { response_time_ms: response.elapsed_ms, status_code: response.status, details: details }
        return Outcome.pass(**timing) if settings.status_code_list.include?(response.status)

        Outcome.fail(error_code: "unexpected_status", error_message: "HTTP #{response.status}", **timing)
      end

      private

      def settings
        @check.typed_settings
      end

      # Without the custom_http feature (spec 031, after a downgrade) the stored method, headers, body and auth are
      # kept but ignored: a plain GET.
      def request_options
        return { method: "GET", follow_redirects: settings.follow_redirects, headers: [], body: nil, basic_auth: nil } unless custom_http?

        secrets = @check.typed_secrets
        { method: settings.http_method, follow_redirects: settings.follow_redirects,
          headers: secrets&.headers.to_a.map { [ it["name"], it["value"] ] }, body: secrets&.body,
          basic_auth: secrets&.basic_auth }
      end

      def custom_http?
        !@check.custom_http_used? || @check.account.plan_gate.feature?(:custom_http)
      end

      # 2400 ms is "2.4 s", 2000 ms is "2 s".
      def seconds(ms)
        "#{(ms / 1000.0).round(1).to_s.delete_suffix('.0')} s"
      end
    end
  end
end
