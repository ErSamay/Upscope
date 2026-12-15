require "rails_helper"

RSpec.describe "API v1: alert channels", type: :request do
  let(:raw) { "ups_test_#{SecureRandom.base58(32)}" }
  let(:api_key) { create(:api_key, :read, raw_key: raw) }

  it "lists channels without their configuration or secrets" do
    channel = create(:alert_channel, :slack, account: api_key.account)
    create(:alert_channel, :slack)

    get "/api/v1/alert_channels", headers: api_headers(raw)

    expect(json["data"]).to eq([ { "id" => channel.id, "kind" => "slack", "name" => "Ops Slack", "enabled" => true,
                                   "events" => { "down" => true, "up" => true, "expiry" => true } } ])
    expect(response.body).not_to include("hooks.slack.com")

    get "/api/v1/alert_channels/#{channel.id}", headers: api_headers(raw)
    expect(json.dig("data", "id")).to eq(channel.id)
  end
end
