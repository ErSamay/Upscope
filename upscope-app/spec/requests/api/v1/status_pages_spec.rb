require "rails_helper"

RSpec.describe "API v1: status pages", type: :request do
  let(:raw) { "ups_test_#{SecureRandom.base58(32)}" }
  let(:api_key) { create(:api_key, :read, raw_key: raw) }

  it "lists pages with public URL and monitor ids, never the password digest" do
    page = create(:status_page, account: api_key.account, password_enabled: true, password: "secret-pass-123")
    check = create(:check, account: api_key.account)
    create(:status_page_check, status_page: page, check: check)
    create(:status_page)

    get "/api/v1/status_pages", headers: api_headers(raw)

    expect(json["data"].sole).to include("id" => page.id, "slug" => page.slug, "monitor_ids" => [ check.id ])
    expect(json["data"].sole["public_url"]).to include(page.slug)
    expect(response.body).not_to include("password")

    get "/api/v1/status_pages/#{page.id}", headers: api_headers(raw)
    expect(json.dig("data", "id")).to eq(page.id)
  end
end
