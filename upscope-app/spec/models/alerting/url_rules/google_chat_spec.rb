require "rails_helper"

RSpec.describe Alerting::UrlRules::GoogleChat do
  [ "https://chat.googleapis.com/v1/spaces/AAA/messages?key=k" ].each do |url|
    it "accepts #{url}" do
      expect(described_class.valid?(URI(url))).to be true
    end
  end

  [ "https://chat.googleapis.com/v2/spaces/AAA", "https://googleapis.com/v1/spaces/AAA" ].each do |url|
    it "rejects #{url}" do
      expect(described_class.valid?(URI(url))).to be false
    end
  end

  it "has an error message" do
    expect(I18n.t("activerecord.errors.models.alert_channel.attributes.secret.webhook_url.#{described_class.error_key}")).not_to include("missing")
  end
end
