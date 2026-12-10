module Alerting
  module Channels
    # Discord webhook (spec 017): one embed. Mentions are turned off, so a monitor name cannot ping @everyone.
    class DiscordChannel < ChatChannel
      SUCCESS_STATUSES = [ 200, 204 ].freeze
      COLORS = { down: 0xEF4444, up: 0x22C55E, warning: 0xF59E0B, info: 0x5B5BF0 }.freeze
      MAX_DESCRIPTION = 4096

      def payload
        embed = { title: message.title.truncate(256), description: message.text.to_s.truncate(MAX_DESCRIPTION),
                  color: COLORS.fetch(message.severity), timestamp: Time.current.utc.iso8601 }
        embed[:url] = message.url if message.url
        if message.fields.any?
          embed[:fields] = message.fields.first(25).map { |label, value| { name: label.to_s.truncate(256), value: value.to_s.truncate(1024), inline: true } }
        end
        { embeds: [ embed ], allowed_mentions: { parse: [] } }
      end
    end
  end
end
