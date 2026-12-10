module Alerting
  # Telegram bot settings from ENV (spec 017). Without a token the Telegram channel cannot be added or used.
  module Telegram
    API = "https://api.telegram.org".freeze

    def self.configured? = token.present? && username.present?

    def self.token = ENV["TELEGRAM_BOT_TOKEN"].presence

    def self.username = ENV["TELEGRAM_BOT_USERNAME"].presence&.delete_prefix("@")

    def self.webhook_secret = ENV["TELEGRAM_WEBHOOK_SECRET"].presence

    def self.api_url(method) = "#{API}/bot#{token}/#{method}"

    def self.start_link(code) = "https://t.me/#{username}?start=#{code}"

    def self.group_link(code) = "https://t.me/#{username}?startgroup=#{code}"
  end
end
