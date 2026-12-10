require "rails_helper"

RSpec.describe "Leave workspace", type: :request do
  let(:user) { create(:user, :with_account) }
  let(:other) { create(:account, name: "Other Co") }

  before { sign_in user }

  it "leaves the current workspace and lands in another" do
    membership = create(:membership, user: user, account: other, role: "member")
    patch "/current_account", params: { account_id: other.id }

    post "/leave"

    expect(flash[:notice]).to eq("You left Other Co.")
    expect(Membership.exists?(membership.id)).to be(false)
    follow_redirect!
    expect(response).to have_http_status(:ok)
  end

  it "keeps the last owner" do
    post "/leave"

    expect(flash[:alert]).to eq("A workspace needs at least one owner.")
    expect(user.memberships.count).to eq(1)
  end
end
