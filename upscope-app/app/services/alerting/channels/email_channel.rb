require "net/smtp"

module Alerting
  module Channels
    # Sends AlertMailer now, inside Alerting::DeliverAlertJob (spec 007).
    class EmailChannel < Base
      ERRORS = [
        Net::SMTPServerBusy, Net::SMTPSyntaxError, Net::SMTPFatalError, Net::SMTPAuthenticationError,
        Net::OpenTimeout, Net::ReadTimeout, Errno::ECONNREFUSED, SocketError
      ].freeze

      def deliver!
        AlertMailer.public_send(delivery.event, delivery).deliver_now
      rescue *ERRORS => error
        raise DeliveryError, "#{error.class}: #{error.message}"
      end

      def skip_reason
        user = delivery.alert_channel.membership&.user
        return I18n.t("alerting.skip.membership_gone") if user.nil?

        I18n.t("alerting.skip.unconfirmed") unless user.confirmed?
      end

      def recipient_label
        delivery.alert_channel.email_address || super
      end
    end
  end
end
