module Alerting
  module Channels
    # Telegram through our bot (spec 017): sendMessage to the linked chat, HTML formatted, every value escaped.
    class TelegramChannel < ChatChannel
      GONE_STATUSES = [ 403 ].freeze
      MAX_TEXT = 4096

      def url
        Telegram.api_url("sendMessage")
      end

      def payload
        { chat_id: channel.chat_id, text: text, parse_mode: "HTML", disable_web_page_preview: true }
      end

      def success?(response)
        response.status == 200 && JSON.parse(response.body.to_s)["ok"] == true
      rescue JSON::ParserError
        false
      end

      def skip_reason
        return I18n.t("alerting.skip.telegram_not_configured") unless Telegram.configured?

        super
      end

      def recipient_label
        channel.config["chat_title"].presence || super
      end

      private

      # The text is cut before the link, so the link and the tags stay whole.
      def text
        head = "<b>#{escape(message.title)}</b>"
        body = [ escape(message.text), *message.fields.map { |label, value| "#{escape(label)}: #{escape(value)}" } ].compact_blank.join("\n")
        link = message.url ? %(<a href="#{escape(message.url)}">#{escape(message.link_label)}</a>) : nil
        room = MAX_TEXT - head.length - link.to_s.length - 4
        [ head, truncate_escaped(body, room), link ].compact_blank.join("\n\n")
      end

      def escape(value) = ERB::Util.html_escape(value.to_s).to_str

      # Never cuts inside an entity like &amp;.
      def truncate_escaped(text, room)
        return text if text.length <= room

        text[0, room - 1].sub(/&[#\w]*\z/, "") + "…"
      end
    end
  end
end
