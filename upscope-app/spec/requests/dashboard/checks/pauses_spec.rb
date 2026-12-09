require "rails_helper"

RSpec.describe "Pause and resume a monitor", type: :request do
  let(:user) { create(:user, :with_account) }
  let(:check) { create(:check, account: user.accounts.sole, status: "up") }

  before { sign_in user }

  it "pauses and resumes, back to the list with its filters" do
    post "/monitors/#{check.id}/pause", params: { return_to: "/monitors?q=api&status=up" }

    expect(response).to redirect_to("/monitors?q=api&status=up")
    expect(response).to have_http_status(:see_other)
    expect(flash[:notice]).to eq("Monitor paused.")
    expect(check.reload).to be_paused

    delete "/monitors/#{check.id}/pause", params: { return_to: "/monitors/#{check.id}" }

    expect(response).to redirect_to("/monitors/#{check.id}")
    expect(flash[:notice]).to eq("Monitor resumed.")
    expect(check.reload).to be_pending
  end

  it "shows the same notice for a check that is already paused" do
    check.update_columns(status: "paused")

    post "/monitors/#{check.id}/pause"

    expect(flash[:notice]).to eq("Monitor paused.")
  end

  [ "https://evil.com/monitors", "//evil.com/monitors", "/admin", "/monitorsx", "javascript:alert(1)", "" ].each do |bad|
    it "ignores return_to #{bad.inspect}" do
      post "/monitors/#{check.id}/pause", params: { return_to: bad }

      expect(response).to redirect_to("/monitors")
    end
  end

  it "returns 404 for another account's monitor" do
    other = create(:check)

    post "/monitors/#{other.id}/pause"

    expect(response).to have_http_status(:not_found)
    expect(other.reload).not_to be_paused
  end

  it "redirects to login when logged out" do
    sign_out user
    post "/monitors/#{check.id}/pause"

    expect(response).to redirect_to("/login")
  end
end
