module Alerting
  module Channels
    # Parent of the chat senders (spec 017). Each subclass turns the Message into its payload and says which
    # answers mean success and "gone for good".
    class ChatChannel < Base
      GONE_STATUSES = [ 404 ].freeze
      SUCCESS_STATUSES = [ 200 ].freeze

      def deliver!
        WebhookSender.new(self).call
      end

      def url
        channel.webhook_url
      end

      def payload
        raise NotImplementedError, "#{self.class} must define #payload"
      end

      # Serialized once by WebhookSender, so a signature can cover the exact bytes (spec 018).
      def request_body
        payload.to_json
      end

      def request_headers(_body)
        [ [ "Content-Type", "application/json" ] ]
      end

      def success?(response)
        self.class::SUCCESS_STATUSES.include?(response.status)
      end

      def gone_reason(response)
        return unless self.class::GONE_STATUSES.include?(response.status)

        I18n.t("alerting.disabled_reasons.gone", provider: provider_label, status: response.status)
      end
    end
  end
end
