require "rails_helper"

RSpec.describe "API v1: pause and resume", type: :request do
  let(:raw) { "ups_test_#{SecureRandom.base58(32)}" }
  let(:api_key) { create(:api_key, raw_key: raw) }
  let(:check) { create(:check, account: api_key.account, status: "up") }

  it "pauses and resumes a monitor" do
    post "/api/v1/monitors/#{check.id}/pause", headers: api_headers(raw)
    expect(response).to have_http_status(:ok)
    expect(json.dig("data", "status")).to eq("paused")

    delete "/api/v1/monitors/#{check.id}/pause", headers: api_headers(raw)
    expect(json.dig("data", "status")).to eq("pending")
  end
end
