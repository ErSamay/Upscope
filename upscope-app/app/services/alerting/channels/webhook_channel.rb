module Alerting
  module Channels
    # Signed JSON to the user's own endpoint (spec 018). The body is serialized once; the same bytes are signed
    # and sent. User headers go first, ours after (reserved names cannot be set by the user).
    class WebhookChannel < ChatChannel
      USER_AGENT = "Upscope-Webhooks/1".freeze
      GONE_STATUSES = [ 410 ].freeze

      def payload
        @payload ||= delivery ? WebhookPayload.new(delivery).call : WebhookPayload.test(channel)
      end

      def request_headers(body)
        timestamp = Time.current.to_i
        secrets = channel.typed_secrets
        user = secrets.headers.map { [ it["name"], it["value"] ] }
        user + [
          [ "Content-Type", "application/json" ], [ "User-Agent", USER_AGENT ],
          [ "X-Upscope-Event", payload[:type] ], [ "X-Upscope-Delivery", payload[:id] ],
          [ "X-Upscope-Timestamp", timestamp.to_s ],
          [ "X-Upscope-Signature", WebhookSignature.header(secrets.signing_secret, timestamp, body) ]
        ]
      end

      def success?(response)
        (200..299).cover?(response.status)
      end

      def gone_reason(response)
        I18n.t("alerting.disabled_reasons.endpoint_stop", status: response.status) if GONE_STATUSES.include?(response.status)
      end
    end
  end
end
