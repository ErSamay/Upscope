module Monitoring
  # Error codes a checker can report, with their UI labels in config/locales/en/monitoring.en.yml.
  module ErrorCodes
    ALL = %w[
      timeout connection_refused connection_reset dns_failure ssl_error
      too_many_redirects blocked_target invalid_url unexpected_status
      keyword_missing keyword_found no_ping_reply no_heartbeat slow_response
    ].freeze

    module_function

    # status_code fills "HTTP %{code}" for unexpected_status.
    def label(code, status_code: nil)
      raise ArgumentError, "Unknown error code: #{code}" unless ALL.include?(code.to_s)

      I18n.t("monitoring.error_codes.#{code}", code: status_code)
    end
  end
end
