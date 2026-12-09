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
        AlertMailer.public_send(mailer_method, delivery).deliver_now
      rescue *ERRORS => error
        raise DeliveryError, "#{error.class}: #{error.message}"
      end

      # down and up have their own emails. Both expiry events use one (spec 015).
      def mailer_method
        delivery.event_down? || delivery.event_up? ? delivery.event : "expiry"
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
