module Alerting
  module Channels
    # Microsoft Teams Workflows webhook (spec 017): one Adaptive Card attachment.
    class TeamsChannel < ChatChannel
      SUCCESS_STATUSES = [ 200, 202 ].freeze
      COLORS = { down: "Attention", up: "Good", warning: "Warning", info: "Accent" }.freeze

      def payload
        body = [
          { type: "TextBlock", text: message.title, weight: "Bolder", size: "Medium", wrap: true, color: COLORS.fetch(message.severity) },
          { type: "TextBlock", text: message.text.to_s, wrap: true }
        ]
        body << { type: "FactSet", facts: message.fields.map { |label, value| { title: label.to_s, value: value.to_s } } } if message.fields.any?
        card = { type: "AdaptiveCard", "$schema": "http://adaptivecards.io/schemas/adaptive-card.json", version: "1.4", body: body }
        card[:actions] = [ { type: "Action.OpenUrl", title: message.link_label, url: message.url } ] if message.url
        { type: "message", attachments: [ { contentType: "application/vnd.microsoft.card.adaptive", content: card } ] }
      end
    end
  end
end
