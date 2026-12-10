require "rails_helper"

RSpec.describe Alerting::UrlRules::Slack do
  [ "https://hooks.slack.com/services/T0/B0/xyz" ].each do |url|
    it "accepts #{url}" do
      expect(described_class.valid?(URI(url))).to be true
    end
  end

  [ "https://hooks.slack.com/workflows/T0/x", "https://evil.com/services/T0", "https://hooks.slack.com.evil.com/services/x" ].each do |url|
    it "rejects #{url}" do
      expect(described_class.valid?(URI(url))).to be false
    end
  end

  it "has an error message" do
    expect(I18n.t("activerecord.errors.models.alert_channel.attributes.secret.webhook_url.#{described_class.error_key}")).not_to include("missing")
  end
end
