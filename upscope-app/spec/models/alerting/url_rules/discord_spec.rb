require "rails_helper"

RSpec.describe Alerting::UrlRules::Discord do
  [ "https://discord.com/api/webhooks/1/abc", "https://discordapp.com/api/webhooks/1/abc", "https://ptb.discord.com/api/webhooks/1/a", "https://canary.discord.com/api/webhooks/1/a" ].each do |url|
    it "accepts #{url}" do
      expect(described_class.valid?(URI(url))).to be true
    end
  end

  [ "https://discord.com/channels/1", "https://evildiscord.com/api/webhooks/1" ].each do |url|
    it "rejects #{url}" do
      expect(described_class.valid?(URI(url))).to be false
    end
  end

  it "has an error message" do
    expect(I18n.t("activerecord.errors.models.alert_channel.attributes.secret.webhook_url.#{described_class.error_key}")).not_to include("missing")
  end
end
