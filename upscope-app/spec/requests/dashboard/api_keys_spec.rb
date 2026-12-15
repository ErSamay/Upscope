require "rails_helper"

RSpec.describe "Dashboard: API keys", type: :request do
  let(:owner) { create(:user, :with_account) }
  let(:account) { owner.accounts.sole }

  it "creates a key and shows it once, without keeping it in the session or flash" do
    sign_in owner

    post "/api_keys", params: { api_key: { name: "Terraform", access: "write" } }, as: :turbo_stream

    key = account.api_keys.sole
    raw = response.body[/ups_test_[1-9A-HJ-NP-Za-km-z]{32}/]
    expect(ApiKey.digest(raw)).to eq(key.token_digest)
    expect(key).to have_attributes(name: "Terraform", access: "write", created_by: owner)
    expect(response.headers["Cache-Control"]).to include("no-store")
    expect(flash.to_h.values.join).not_to include(raw)
    expect(session.to_h.values.join).not_to include(raw)

    get "/integrations"
    expect(response.body).to include("Terraform").and include(key.token_prefix).and include("Never")
    expect(response.body).not_to include(raw)
  end

  it "shows errors in the modal" do
    sign_in owner

    post "/api_keys", params: { api_key: { name: "", access: "read" } }, as: :turbo_stream

    expect(response).to have_http_status(:unprocessable_content)
    expect(account.api_keys).to be_empty
  end

  it "revokes a key and keeps the row" do
    key = create(:api_key, account: account, created_by: owner)
    sign_in owner

    delete "/api_keys/#{key.id}"

    expect(key.reload.revoked_at).to be_present
    follow_redirect!
    expect(response.body).to include("Revoked")
  end

  it "shows a removed creator as Former member" do
    create(:api_key, account: account, created_by: create(:user))
    sign_in owner

    get "/integrations"

    expect(response.body).to include("Former member")
  end

  it "refuses members with the dashboard's forbidden answer" do
    key = create(:api_key, account: account)
    sign_in create(:membership, account: account, role: "member").user

    post "/api_keys", params: { api_key: { name: "x", access: "read" } }, as: :turbo_stream
    delete "/api_keys/#{key.id}"

    expect(response).to have_http_status(:see_other)
    expect(flash[:alert]).to be_present
    expect(key.reload.revoked_at).to be_nil
    expect(account.api_keys.count).to eq(1)
  end

  it "is 404 for another account's key" do
    sign_in owner

    delete "/api_keys/#{create(:api_key).id}"

    expect(response).to have_http_status(:not_found)
  end

  it "shows the API reference to members" do
    sign_in create(:membership, account: account, role: "member").user

    get "/integrations/api"

    expect(response.body).to include("/api/v1/monitors").and include("Authorization")
  end
end
