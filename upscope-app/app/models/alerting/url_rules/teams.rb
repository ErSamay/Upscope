module Alerting
  module UrlRules
    # Microsoft Teams Workflows webhooks (spec 017). Office 365 connector URLs were retired in May 2026,
    # so they get their own message.
    class Teams < Base
      HOST_SUFFIXES = %w[.logic.azure.com .powerplatform.com].freeze
      RETIRED_SUFFIXES = %w[.webhook.office.com].freeze

      def self.error_key(uri = nil)
        host = uri&.host.to_s.downcase
        RETIRED_SUFFIXES.any? { host.end_with?(it) } ? :teams_connector_retired : super
      end
    end
  end
end
