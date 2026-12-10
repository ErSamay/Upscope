module Alerting
  module Channels
    # Slack incoming webhook (spec 017): text is the notification fallback, blocks are what people see.
    class SlackChannel < ChatChannel
      GONE_STATUSES = [ 404, 410 ].freeze
      MAX_TEXT = 3000

      def payload
        blocks = [
          { type: "header", text: { type: "plain_text", text: message.title.truncate(150), emoji: true } },
          { type: "section", text: { type: "mrkdwn", text: escape(message.text).truncate(MAX_TEXT) } }
        ]
        if message.fields.any?
          blocks << { type: "context", elements: message.fields.first(10).map { |label, value| { type: "mrkdwn", text: "*#{escape(label)}:* #{escape(value)}" } } }
        end
        if message.url
          blocks << { type: "actions", elements: [ { type: "button", text: { type: "plain_text", text: message.link_label }, url: message.url } ] }
        end
        { text: escape(message.title), blocks: blocks }
      end

      # Slack mrkdwn treats &, < and > as control characters.
      def escape(value)
        value.to_s.gsub("&", "&amp;").gsub("<", "&lt;").gsub(">", "&gt;")
      end
    end
  end
end
