module Monitoring
  module Checkers
    # Loads the URL like HttpChecker, then applies the keyword rule (spec 011).
    # The HTTP status is checked first: a 500 page is unexpected_status, whatever text it contains.
    class KeywordChecker
      def initialize(check)
        @check = check
        @http = HttpChecker.new(check)
      end

      def call
        response = @http.fetch
        return response if response.is_a?(Outcome)

        outcome = @http.outcome_for(response)
        return outcome unless outcome.passed?

        found = KeywordMatcher.match?(decode(response), settings.keyword, case_sensitive: settings.case_sensitive)
        @http.check_slow(apply_rule(outcome, found))
      end

      private

      def settings
        @check.typed_settings
      end

      def apply_rule(outcome, found)
        details = outcome.details.merge(keyword_found: found)
        broken = settings.keyword_mode == "present" ? !found : found
        return outcome.with(details: details) unless broken

        code = found ? "keyword_found" : "keyword_missing"
        Outcome.fail(error_code: code, error_message: ErrorCodes.label(code), response_time_ms: outcome.response_time_ms,
                     status_code: outcome.status_code, details: details)
      end

      # The charset from Content-Type, else UTF-8. Invalid bytes are replaced.
      def decode(response)
        body = response.body.to_s.dup
        encoding = charset(response) || Encoding::UTF_8
        body.force_encoding(encoding).encode(Encoding::UTF_8, invalid: :replace, undef: :replace).scrub
      rescue EncodingError
        body.force_encoding(Encoding::UTF_8).scrub
      end

      def charset(response)
        header = Array(response.headers.to_h.find { |name, _| name.to_s.casecmp?("content-type") }&.last).join(";")
        name = header[/charset="?([\w.:-]+)/i, 1]
        name && Encoding.find(name)
      rescue ArgumentError
        nil
      end
    end
  end
end
