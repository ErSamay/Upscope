require "rails_helper"

RSpec.describe "Invitation links", type: :request do
  let(:account) { create(:account, name: "Acme") }
  let(:raw) { "raw-token-123" }

  def invitation(**attrs)
    @invitation ||= create(:invitation, account: account, raw_token: raw, email: "ana@example.org", **attrs)
  end

  it "asks a logged-in invitee to join, then lands them in the workspace" do
    user = create(:user, :with_account, email: "Ana@example.org")
    invitation(role: "admin")
    sign_in user

    get "/invite/#{raw}"
    expect(response.body).to include("Join Acme as Admin?")

    patch "/invite/#{raw}"
    expect(response).to redirect_to("/")
    expect(user.memberships.find_by(account: account).role).to eq("admin")
    create(:check, account: account, name: "acme-api")
    get "/monitors"
    expect(response.body).to include("acme-api")
  end

  it "sends an existing user to log in, then back to the link" do
    user = create(:user, email: "ana@example.org")
    invitation

    get "/invite/#{raw}"
    expect(response).to redirect_to("/login")

    post "/login", params: { user: { email: user.email, password: "password123" } }
    expect(response).to redirect_to("/invite/#{raw}")
  end

  it "tells a user logged in with another email to log out" do
    sign_in create(:user, :with_account)
    invitation

    get "/invite/#{raw}"
    expect(response.body).to include("This invitation is for ana@example.org. Log out and open the link again.")

    patch "/invite/#{raw}"
    expect(account.memberships).to be_empty
  end

  it "signs up a new person with the email fixed, confirmed, and without a workspace of their own" do
    invitation(role: "member")

    get "/invite/#{raw}"
    expect(response).to redirect_to("/signup")
    get "/signup"
    expect(response.body).to include("You are joining Acme.").and include("readonly")

    expect {
      post "/signup", params: { user: { name: "Ana", email: "evil@example.org", password: "password123", timezone: "Etc/UTC" } }
    }.not_to change(Account, :count)

    user = User.find_by!(email: "ana@example.org")
    expect(user).to be_confirmed
    expect(user.memberships.sole).to have_attributes(account_id: account.id, role: "member")
    expect(invitation.reload.accepted_at).to be_present
    expect(response).to redirect_to("/")
  end

  it "lets anyone with a notify-only link accept alerts, without logging in" do
    invitation(role: "notify_only")

    get "/invite/#{raw}"
    expect(response.body).to include("Receive alerts from Acme?")

    patch "/invite/#{raw}"
    expect(response.body).to include("ana@example.org now receives alerts from Acme.")
    membership = account.memberships.sole
    expect(membership.role).to eq("notify_only")
    expect(membership.email_alert_channel).to be_present
  end

  it "says an expired, revoked or used link is no longer valid" do
    invitation(expires_at: 1.minute.ago)

    get "/invite/#{raw}"
    expect(response).to have_http_status(:gone)
    expect(response.body).to include("This invitation is no longer valid. Ask for a new one.")

    get "/invite/unknown"
    expect(response).to have_http_status(:gone)
  end

  it "explains that there is no free seat when the plan shrank since the invite (spec 031)" do
    invitation(role: "member")
    create(:membership, account: account, role: "owner")
    account.update!(plan_key: "free")

    get "/invite/#{raw}"

    expect(response).to have_http_status(:conflict)
    expect(response.body).to include("This workspace has no free seats. Ask the owner to upgrade.")
    expect { Accounts::AcceptInvitation.new(invitation: invitation, user: create(:user)).call }.to raise_error(Plans::LimitReached)
  end
end
