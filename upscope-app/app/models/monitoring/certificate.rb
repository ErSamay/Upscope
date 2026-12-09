require "openssl"

module Monitoring
  # The leaf certificate of a monitored host (spec 015). Times are UTC.
  Certificate = Data.define(:not_after, :issuer, :subject, :host) do
    FIELD_LIMIT = 255

    def self.from_x509(cert, host:)
      new(not_after: cert.not_after.utc, issuer: name_of(cert.issuer, %w[O CN]), subject: name_of(cert.subject, %w[CN O]), host: host)
    end

    # The first present entry, for example the organization of the issuer.
    def self.name_of(name, keys)
      entries = name.to_a.to_h { |key, value, _type| [ key, value ] }
      keys.filter_map { |key| entries[key].presence }.first&.truncate(FIELD_LIMIT)
    end

    # For Outcome#details: ISO 8601 times, JSON safe.
    def to_details
      { not_after: not_after.iso8601, issuer: issuer, subject: subject, host: host }
    end
  end
end
