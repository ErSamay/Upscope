require "rails_helper"

RSpec.describe "Switch workspace", type: :request do
  let(:user) { create(:user, :with_account) }
  let(:other) { create(:account, name: "Other Co") }

  before { sign_in user }

  it "switches to another workspace of the user and stays there" do
    create(:membership, user: user, account: other, role: "member")
    create(:check, account: other, name: "other-co-api")

    patch "/current_account", params: { account_id: other.id }
    expect(response).to redirect_to("/")

    get "/monitors"
    expect(response.body).to include("other-co-api").and include("✓ Other Co")
  end

  it "returns 404 for a workspace the user is not in" do
    patch "/current_account", params: { account_id: other.id }

    expect(response).to have_http_status(:not_found)
  end

  it "refuses a workspace where the user is notify-only" do
    create(:membership, user: user, account: other, role: "notify_only")
    patch "/current_account", params: { account_id: other.id }
    expect(flash[:alert]).to eq("You do not have access to that.")
  end

  it "falls back to another workspace when removed from the current one" do
    membership = create(:membership, user: user, account: other, role: "member")
    patch "/current_account", params: { account_id: other.id }
    membership.destroy!
    create(:check, account: user.accounts.sole, name: "own-api")

    get "/monitors"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("own-api")
  end
end
