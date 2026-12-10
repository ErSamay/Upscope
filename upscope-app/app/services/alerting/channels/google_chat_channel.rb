module Alerting
  module Channels
    # Google Chat space webhook (spec 017): plain text with Chat's simple formatting.
    class GoogleChatChannel < ChatChannel
      MAX_TEXT = 4000

      def payload
        lines = [ "*#{message.title}*", message.text.to_s ]
        lines += message.fields.map { |label, value| "#{label}: #{value}" }
        lines << message.url if message.url
        { text: lines.compact_blank.join("\n").truncate(MAX_TEXT) }
      end
    end
  end
end
