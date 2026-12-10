require "openssl"

module Alerting
  # Signature of an outgoing webhook (spec 018): "v1=" + hex HMAC-SHA256 of "<timestamp>.<raw body>". Pure.
  module WebhookSignature
    VERSION = "v1".freeze

    def self.header(secret, timestamp, body)
      "#{VERSION}=#{OpenSSL::HMAC.hexdigest('SHA256', secret, "#{timestamp}.#{body}")}"
    end

    # What a receiver does: recompute and compare in constant time. Used by our own tests.
    def self.valid?(secret, timestamp, body, signature)
      ActiveSupport::SecurityUtils.secure_compare(header(secret, timestamp, body), signature.to_s)
    end
  end
end
