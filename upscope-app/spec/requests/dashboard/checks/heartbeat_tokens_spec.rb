require "rails_helper"

RSpec.describe "Regenerate a heartbeat URL", type: :request do
  let(:user) { create(:user, :with_account) }
  let(:check) { create(:check, :heartbeat, account: user.accounts.sole) }

  before { sign_in user }

  it "makes a new token and the old URL stops working" do
    old = check.heartbeat_token

    post "/monitors/#{check.id}/heartbeat_token"

    expect(response).to redirect_to("/monitors/#{check.id}/edit")
    expect(flash[:notice]).to eq("New heartbeat URL created. Update your jobs.")
    expect(check.reload.heartbeat_token).not_to eq(old)

    get "/hb/#{old}"
    expect(response).to have_http_status(:not_found)
    get "/hb/#{check.heartbeat_token}"
    expect(response).to have_http_status(:ok)
  end

  it "answers 404 for another account's monitor" do
    other = create(:check, :heartbeat)

    post "/monitors/#{other.id}/heartbeat_token"

    expect(response).to have_http_status(:not_found)
    expect(other.reload.heartbeat_token).to eq(other.heartbeat_token)
  end

  it "answers 404 for a monitor that is not a heartbeat" do
    http = create(:check, account: user.accounts.sole)

    post "/monitors/#{http.id}/heartbeat_token"

    expect(response).to have_http_status(:not_found)
    expect(http.reload.heartbeat_token).to be_nil
  end
end
