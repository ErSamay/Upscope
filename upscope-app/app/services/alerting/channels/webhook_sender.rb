module Alerting
  module Channels
    # POSTs a chat sender's JSON payload and maps the answer (spec 017). Shared by Slack, Discord, Teams,
    # Google Chat and Telegram. Goes through Monitoring::Http::Client, so its SSRF guard applies.
    # The URL is never put in an error message: it is a secret (and holds the Telegram bot token).
    class WebhookSender
      TIMEOUT = 10
      RETRY_CAP = 600
      RETRYABLE = [
        Monitoring::Http::Error::Timeout, Monitoring::Http::Error::ConnectionRefused,
        Monitoring::Http::Error::ConnectionReset, Monitoring::Http::Error::DnsFailure, Monitoring::Http::Error::SslError
      ].freeze

      # sender answers url, payload, success?(response), gone_reason(response) and provider_label.
      def initialize(sender)
        @sender = sender
      end

      def call
        response = post
        return response if @sender.success?(response)

        reason = @sender.gone_reason(response)
        raise ChannelGone, reason if reason

        raise failure(response)
      rescue *RETRYABLE => error
        raise DeliveryError, "#{@sender.provider_label}: #{error.message}"
      rescue Monitoring::Http::Error => error
        raise DeliveryError.new("#{@sender.provider_label}: #{error.message}", permanent: true)
      end

      private

      def post
        body = @sender.request_body
        Monitoring::Http::Client.new(@sender.url, timeout: TIMEOUT, method: "POST", follow_redirects: false,
                                                  headers: @sender.request_headers(body), body: body, max_body_bytes: 65_536).call
      end

      def failure(response)
        message = I18n.t("alerting.errors.http_status", provider: @sender.provider_label, status: response.status,
                                                        body: response.body.to_s.squish.truncate(200).presence || "-")
        if (300..399).cover?(response.status)
          DeliveryError.new(I18n.t("alerting.errors.redirect", provider: @sender.provider_label, status: response.status), permanent: true)
        elsif response.status == 429
          DeliveryError.new(message, retry_in: retry_after(response))
        elsif response.status >= 500
          DeliveryError.new(message)
        else
          DeliveryError.new(message, permanent: true)
        end
      end

      # Retry-After header, else Discord's retry_after or Telegram's parameters.retry_after in the body. Seconds.
      def retry_after(response)
        header = response.headers.to_h.find { |name, _| name.to_s.casecmp?("retry-after") }&.last
        value = Array(header).first.presence || from_body(response.body)
        value && Float(value, exception: false)&.ceil&.clamp(1, RETRY_CAP)
      end

      def from_body(body)
        json = JSON.parse(body.to_s)
        json.is_a?(Hash) ? json["retry_after"] || json.dig("parameters", "retry_after") : nil
      rescue JSON::ParserError
        nil
      end
    end
  end
end
