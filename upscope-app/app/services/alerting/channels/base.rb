module Alerting
  module Channels
    # Interface of a channel. deliver! sends or raises Alerting::DeliveryError.
    # skip_reason returns a string when the delivery must not be sent at all.
    class Base
      attr_reader :delivery

      def initialize(delivery)
        @delivery = delivery
      end

      def deliver!
        raise NotImplementedError, "#{self.class} must define #deliver!"
      end

      def skip_reason
        nil
      end

      # Shown on the incident timeline.
      def recipient_label
        delivery.alert_channel.name
      end
    end
  end
end
