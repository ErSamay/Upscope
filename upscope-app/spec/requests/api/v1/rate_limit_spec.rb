require "rails_helper"

RSpec.describe "API v1: rate limits", type: :request do
  let(:raw) { "ups_test_#{SecureRandom.base58(32)}" }
  let!(:api_key) { create(:api_key, :read, raw_key: raw) }

  before { RATE_LIMIT_STORE.clear }
  after { RATE_LIMIT_STORE.clear }

  it "answers 429 with Retry-After after 120 requests a minute per key" do
    120.times { get "/api/v1/account", headers: api_headers(raw) }
    expect(response).to have_http_status(:ok)

    get "/api/v1/account", headers: api_headers(raw)

    expect(response).to have_http_status(:too_many_requests)
    expect(response.headers["Retry-After"]).to eq("60")
    expect(json.dig("error", "code")).to eq("rate_limited")
  end

  it "limits failed authentication by IP to 20 a minute" do
    20.times { get "/api/v1/account", headers: { "Authorization" => "Bearer wrong" } }
    expect(response).to have_http_status(:unauthorized)

    get "/api/v1/account", headers: api_headers(raw)

    expect(response).to have_http_status(:too_many_requests)
  end
end
