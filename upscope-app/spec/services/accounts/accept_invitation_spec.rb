require "rails_helper"

RSpec.describe Accounts::AcceptInvitation do
  let(:account) { create(:account, timezone: "Europe/Berlin") }

  it "adds an existing user with the invited role and an email alert channel" do
    user = create(:user, email: "ana@example.org")
    invitation = create(:invitation, account: account, email: "ana@example.org", role: "admin")

    membership = described_class.new(invitation: invitation, user: user).call

    expect(membership).to have_attributes(account: account, user: user, role: "admin")
    expect(membership.email_alert_channel).to have_attributes(kind: "email", name: "ana@example.org")
    expect(invitation.reload.accepted_at).to be_present
  end

  it "creates a confirmed user who cannot log in for notify-only" do
    invitation = create(:invitation, account: account, email: "ops@example.org", role: "notify_only")

    membership = described_class.new(invitation: invitation).call

    user = membership.user
    expect(user).to have_attributes(email: "ops@example.org", timezone: "Europe/Berlin")
    expect(user).to be_confirmed
    expect(user.active_for_authentication?).to be(false)
  end

  it "keeps the role of someone already in the workspace and uses up the invitation" do
    existing = create(:membership, account: account, role: "admin")
    invitation = create(:invitation, account: account, email: existing.user.email, role: "member")

    expect(described_class.new(invitation: invitation, user: existing.user).call).to eq(existing)
    expect(existing.reload.role).to eq("admin")
    expect(invitation.reload.accepted_at).to be_present
  end

  it "does nothing with an expired, revoked or used invitation" do
    user = create(:user)
    [ { expires_at: 1.minute.ago }, { revoked_at: Time.current }, { accepted_at: Time.current } ].each do |attrs|
      invitation = create(:invitation, account: account, email: user.email, **attrs)
      expect(described_class.new(invitation: invitation, user: user).call).to be_nil
    end
    expect(account.memberships).to be_empty
  end
end
