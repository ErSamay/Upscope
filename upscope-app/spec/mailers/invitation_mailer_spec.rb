require "rails_helper"

RSpec.describe InvitationMailer do
  it "invites with the inviter, workspace, role and the accept link" do
    inviter = create(:user, name: "Samay")
    invitation = create(:invitation, account: create(:account, name: "Acme"), invited_by: inviter, role: "admin", raw_token: "tok-1")

    mail = described_class.invite(invitation, Invitation.seal("tok-1"))

    expect(mail.to).to eq([ invitation.email ])
    expect(mail.subject).to eq("Samay invited you to Acme on Upscope")
    expect(mail.text_part.body.to_s).to include("as Admin").and include("/invite/tok-1")
  end
end
