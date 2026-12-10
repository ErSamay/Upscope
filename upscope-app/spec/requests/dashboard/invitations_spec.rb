require "rails_helper"

RSpec.describe "Invitations", type: :request do
  let(:owner) { create(:user, :with_account) }
  let(:account) { owner.accounts.sole }

  before { sign_in owner }

  it "invites people and lists those already in the team" do
    expect {
      post "/invitations", params: { invitation: { emails: "ana@example.org, #{owner.email}", role: "admin" } }
    }.to have_enqueued_mail(InvitationMailer, :invite).once

    expect(response).to redirect_to("/team")
    expect(flash[:notice]).to eq("Invitation sent to 1 person. Already members: #{owner.email}")
    expect(account.invitations.sole).to have_attributes(email: "ana@example.org", role: "admin")
  end

  it "shows input errors" do
    post "/invitations", params: { invitation: { emails: "nope", role: "member" } }

    expect(flash[:alert]).to eq("One of the emails is not valid.")
  end

  it "resends with a new link and revokes" do
    invitation = create(:invitation, account: account)
    old = invitation.token_digest

    expect { post "/invitations/#{invitation.id}/resend" }.to have_enqueued_mail(InvitationMailer, :invite)
    expect(invitation.reload.token_digest).not_to eq(old)

    delete "/invitations/#{invitation.id}"
    expect(invitation.reload.revoked_at).to be_present
  end

  it "refuses members" do
    member = create(:membership, account: account, role: "member")
    sign_in member.user

    post "/invitations", params: { invitation: { emails: "ana@example.org", role: "member" } }

    expect(account.invitations).to be_empty
  end

  it "returns 404 for another account's invitation" do
    delete "/invitations/#{create(:invitation).id}"

    expect(response).to have_http_status(:not_found)
  end
end
