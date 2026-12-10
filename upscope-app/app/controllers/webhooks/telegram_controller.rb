module Webhooks
  # Updates from our Telegram bot (spec 017). Telegram sends the secret we gave setWebhook in a header.
  # Replies go back in the response body (a Bot API method call), so no outbound request is needed here.
  class TelegramController < ActionController::API
    rate_limit to: 60, within: 1.minute, store: RATE_LIMIT_STORE, with: -> { head :too_many_requests }

    before_action :verify_secret

    def create
      update = params.to_unsafe_h
      return render(json: reply(update["message"])) if update["message"].is_a?(Hash) && update.dig("message", "text").present?

      chat_member_left(update["my_chat_member"]) if update["my_chat_member"].is_a?(Hash)
      head :ok
    end

    private

    def verify_secret
      expected = Alerting::Telegram.webhook_secret
      given = request.headers["X-Telegram-Bot-Api-Secret-Token"].to_s
      head :unauthorized unless expected && ActiveSupport::SecurityUtils.secure_compare(given, expected)
    end

    def reply(message)
      text = Alerting::LinkTelegramChat.new(message).call
      { method: "sendMessage", chat_id: message.dig("chat", "id"), text: text }
    end

    # The bot was removed from a group or blocked: disable every channel of that chat.
    def chat_member_left(update)
      return unless %w[left kicked].include?(update.dig("new_chat_member", "status"))

      chat_id = update.dig("chat", "id")
      AlertChannel.telegram.where(disabled_at: nil).where("config->>'chat_id' = ?", chat_id.to_s).find_each do |channel|
        channel.disable!(I18n.t("alerting.disabled_reasons.telegram_left"))
      end
    end
  end
end
