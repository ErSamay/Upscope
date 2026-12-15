require "rails_helper"

RSpec.describe "API v1: account", type: :request do
  let(:raw) { "ups_test_#{SecureRandom.base58(32)}" }
  let(:api_key) { create(:api_key, :read, raw_key: raw) }

  it "shows the workspace, plan and usage" do
    create_list(:check, 2, account: api_key.account)

    get "/api/v1/account", headers: api_headers(raw)

    expect(json["data"]).to include("id" => api_key.account_id, "name" => api_key.account.name, "plan" => "free")
    expect(json.dig("data", "usage")).to include("monitors" => 2, "status_pages" => 0)
  end
end
