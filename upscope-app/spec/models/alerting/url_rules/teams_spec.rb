require "rails_helper"

RSpec.describe Alerting::UrlRules::Teams do
  [ "https://prod-01.westus.logic.azure.com/workflows/x", "https://default1.environment.api.powerplatform.com/powerautomate/x" ].each do |url|
    it "accepts #{url}" do
      expect(described_class.valid?(URI(url))).to be true
    end
  end

  [ "https://example.com/workflows/x", "https://logic.azure.com.evil.com/x" ].each do |url|
    it "rejects #{url}" do
      expect(described_class.valid?(URI(url))).to be false
    end
  end

  it "has an error message" do
    expect(I18n.t("activerecord.errors.models.alert_channel.attributes.secret.webhook_url.#{described_class.error_key}")).not_to include("missing")
  end

  it "names the retired Office 365 connector URLs" do
    expect(described_class.error_key(URI("https://acme.webhook.office.com/webhookb2/x"))).to eq(:teams_connector_retired)
    expect(described_class.error_key(URI("https://example.com/"))).to eq(:teams_url)
  end
end
