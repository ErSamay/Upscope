require "rails_helper"

RSpec.describe "Team", type: :request do
  let(:owner) { create(:user, :with_account) }
  let(:account) { owner.accounts.sole }
  let!(:member) { create(:membership, account: account, role: "member") }

  it "lists members and pending invitations" do
    create(:invitation, account: account, email: "pending@example.org")
    sign_in owner

    get "/team"

    expect(response.body).to include(member.user.email).and include("pending@example.org").and include("Invite people")
  end

  it "shows members the team without invitations or controls" do
    create(:invitation, account: account, email: "pending@example.org")
    sign_in member.user

    get "/team"

    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("pending@example.org")
    expect(response.body).not_to include("Invite people")
  end

  it "changes a role, makes an owner and lets an owner step down" do
    sign_in owner

    patch "/team/#{member.id}", params: { membership: { role: "admin" } }
    expect(member.reload.role).to eq("admin")

    patch "/team/#{member.id}", params: { membership: { role: "owner" } }
    expect(member.reload.role).to eq("owner")

    patch "/team/#{owner.memberships.sole.id}", params: { membership: { role: "admin" } }
    expect(owner.memberships.sole.role).to eq("admin")
  end

  it "keeps the last owner" do
    sign_in owner

    patch "/team/#{owner.memberships.sole.id}", params: { membership: { role: "admin" } }

    expect(flash[:alert]).to eq("A workspace needs at least one owner.")
    expect(owner.memberships.sole.role).to eq("owner")
  end

  it "does not let an admin touch an owner or give the owner role" do
    admin = create(:membership, account: account, role: "admin")
    sign_in admin.user

    delete "/team/#{owner.memberships.sole.id}"
    expect(flash[:alert]).to eq("You do not have access to that.")
    patch "/team/#{member.id}", params: { membership: { role: "owner" } }
    expect(member.reload.role).to eq("member")
    patch "/team/#{member.id}", params: { membership: { role: "notify_only" } }
    expect(member.reload.role).to eq("notify_only")
  end

  it "removes a member, keeping the user" do
    sign_in owner

    delete "/team/#{member.id}"

    expect(Membership.exists?(member.id)).to be(false)
    expect(User.exists?(member.user_id)).to be(true)
  end

  it "refuses members" do
    sign_in member.user

    patch "/team/#{owner.memberships.sole.id}", params: { membership: { role: "member" } }

    expect(flash[:alert]).to eq("You do not have access to that.")
  end

  it "returns 404 for another account's member" do
    sign_in owner

    delete "/team/#{create(:membership).id}"

    expect(response).to have_http_status(:not_found)
  end
end
