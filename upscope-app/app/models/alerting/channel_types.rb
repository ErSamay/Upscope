module Alerting
  # Every alert channel kind (spec 017), like Monitoring::CheckTypes. Adding a provider: one line here, a sender,
  # a URL rule if it takes a webhook URL, a form partial, a logo and copy.
  # icon is a logo in app/assets/images/providers/, or an icon in app/assets/images/icons/ for email.
  module ChannelTypes
    Type = Data.define(:key, :label_key, :icon, :sender_class, :secrets_class, :url_rule) do
      # Chat providers and the custom webhook (spec 018) take a URL in secret.webhook_url.
      def webhook_url? = url_rule.present? || key == "webhook"
    end

    WEBHOOK_SECRETS = "AlertChannel::Secrets::Webhook".freeze

    ALL = [
      Type.new(key: "email", label_key: "alerting.types.email.label", icon: "envelope",
               sender_class: "Alerting::Channels::EmailChannel", secrets_class: nil, url_rule: nil),
      Type.new(key: "slack", label_key: "alerting.types.slack.label", icon: "slack",
               sender_class: "Alerting::Channels::SlackChannel", secrets_class: WEBHOOK_SECRETS, url_rule: "Alerting::UrlRules::Slack"),
      Type.new(key: "discord", label_key: "alerting.types.discord.label", icon: "discord",
               sender_class: "Alerting::Channels::DiscordChannel", secrets_class: WEBHOOK_SECRETS, url_rule: "Alerting::UrlRules::Discord"),
      Type.new(key: "teams", label_key: "alerting.types.teams.label", icon: "teams",
               sender_class: "Alerting::Channels::TeamsChannel", secrets_class: WEBHOOK_SECRETS, url_rule: "Alerting::UrlRules::Teams"),
      Type.new(key: "google_chat", label_key: "alerting.types.google_chat.label", icon: "google-chat",
               sender_class: "Alerting::Channels::GoogleChatChannel", secrets_class: WEBHOOK_SECRETS,
               url_rule: "Alerting::UrlRules::GoogleChat"),
      Type.new(key: "telegram", label_key: "alerting.types.telegram.label", icon: "telegram",
               sender_class: "Alerting::Channels::TelegramChannel", secrets_class: nil, url_rule: nil),
      # Any endpoint (spec 018): the URL follows UrlValidator, not a provider rule.
      Type.new(key: "webhook", label_key: "alerting.types.webhook.label", icon: "code-bracket",
               sender_class: "Alerting::Channels::WebhookChannel", secrets_class: "AlertChannel::Secrets::CustomWebhook", url_rule: nil)
    ].index_by(&:key).freeze

    def self.all = ALL.values

    def self.keys = ALL.keys

    def self.find(key) = ALL[key.to_s]

    # Raises KeyError for an unknown kind.
    def self.find!(key) = ALL.fetch(key.to_s)

    # For the AlertChannel kind enum.
    def self.enum_values = keys.index_with(&:itself)
  end
end
