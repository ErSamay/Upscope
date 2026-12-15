module Api
  # Value formats of the API (spec 030).
  module Format
    FILTERED = "[FILTERED]".freeze

    # ISO 8601 in UTC, whole seconds: "2026-12-08T10:00:00Z".
    def self.time(value)
      value&.utc&.iso8601
    end

    # The kind's settings, with every stored secret key shown as [FILTERED] (spec 016 secrets are never returned).
    def self.check_settings(check)
      check.settings.to_h.merge(check.secret_hash.transform_values { FILTERED })
    end
  end
end
