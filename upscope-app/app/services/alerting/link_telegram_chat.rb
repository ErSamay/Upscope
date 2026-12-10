module Alerting
  # Handles "/start <code>" sent to our bot (spec 017): links the chat to the channel with that unexpired code.
  # Returns the text to reply with. The code is single use.
  class LinkTelegramChat
    START = %r{\A/start(?:@\w+)?\s+([A-Za-z0-9_-]{1,64})\s*\z}

    # message is the "message" object of a Telegram update.
    def initialize(message, now: Time.current)
      @message = message.to_h
      @now = now
    end

    def call
      code = @message["text"].to_s[START, 1]
      return I18n.t("alerting.telegram.help") if code.nil?

      channel = AlertChannel.telegram.find_by(link_code: code)
      return I18n.t("alerting.telegram.expired") unless channel&.link_code_valid?(@now)

      link(channel)
      I18n.t("alerting.telegram.connected")
    end

    private

    def link(channel)
      chat = @message["chat"].to_h
      title = chat["title"].presence || @message.dig("from", "first_name").presence || chat["first_name"].presence
      channel.update!(config: channel.config.merge("chat_id" => chat["id"], "chat_title" => title),
                      link_code: nil, link_code_expires_at: nil, disabled_at: nil, disabled_reason: nil)
      ActiveRecord.after_all_transactions_commit { Turbo::StreamsChannel.broadcast_refresh_to(channel) }
    end
  end
end
