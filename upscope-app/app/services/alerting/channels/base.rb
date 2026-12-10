module Alerting
  module Channels
    # Interface of a channel sender. deliver! sends or raises Alerting::DeliveryError or Alerting::ChannelGone.
    # skip_reason returns a string when the delivery must not be sent at all.
    # Built from a delivery, or from a channel and a message for a test (spec 017).
    class Base
      attr_reader :delivery, :channel

      def initialize(delivery = nil, channel: delivery&.alert_channel, message: nil)
        @delivery = delivery
        @channel = channel
        @message = message
      end

      def message
        @message ||= MessageBuilder.new(delivery).call
      end

      def deliver!
        raise NotImplementedError, "#{self.class} must define #deliver!"
      end

      def skip_reason
        I18n.t("alerting.skip.inactive") unless channel.active?
      end

      # Shown on the incident timeline.
      def recipient_label
        channel.name
      end

      def provider_label
        I18n.t(ChannelTypes.find!(channel.kind).label_key)
      end
    end
  end
end
