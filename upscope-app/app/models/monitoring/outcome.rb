module Monitoring
  # What one run of a checker found. Checkers return it, ApplyResult stores it (spec 000 section 7.3).
  Outcome = Data.define(:passed, :response_time_ms, :status_code, :error_code, :error_message, :details) do
    def self.pass(response_time_ms: nil, status_code: nil, details: {})
      new(passed: true, response_time_ms:, status_code:, error_code: nil, error_message: nil, details:)
    end

    def self.fail(error_code:, error_message: nil, response_time_ms: nil, status_code: nil, details: {})
      new(passed: false, response_time_ms:, status_code:, error_code:, error_message:, details:)
    end

    def passed?
      passed
    end
  end
end
