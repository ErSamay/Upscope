require "rails_helper"

RSpec.describe Accounts::InviteMembers do
  include ActiveJob::TestHelper

  let(:owner) { create(:user, :with_account) }
  let(:account) { owner.accounts.sole }

  def invite(emails, role: "member")
    described_class.new(account: account, inviter: owner, emails: emails, role: role).call
  end

  it "parses commas, spaces and case, skips members and emails each new person" do
    result = nil
    expect { result = invite("Ana@example.org, ben@example.org;ana@example.org\n#{owner.email.upcase}") }
      .to have_enqueued_mail(InvitationMailer, :invite).twice

    expect(result.invited).to eq(%w[ana@example.org ben@example.org])
    expect(result.already_members).to eq([ owner.email ])
    expect(account.invitations.pluck(:role, :invited_by_id).uniq).to eq([ [ "member", owner.id ] ])
  end

  it "refreshes an open invitation instead of adding a second, so the old link stops working" do
    invite("ana@example.org")
    old_digest = account.invitations.sole.token_digest

    invite("ana@example.org", role: "admin")

    invitation = account.invitations.sole
    expect(invitation.token_digest).not_to eq(old_digest)
    expect(invitation.role).to eq("admin")
  end

  it "refuses more than 20 emails, bad emails, the owner role and blanks" do
    expect(invite((1..21).map { "p#{it}@example.org" }.join(",")).error).to eq(:too_many)
    expect(invite("ana@example.org, nope").error).to eq(:invalid_email)
    expect(invite("ana@example.org", role: "owner").error).to eq(:role)
    expect(invite(" ").error).to eq(:blank)
    expect(account.invitations).to be_empty
  end

  it "allows at most 50 invitations an hour" do
    # Accepted, so they count for the hour but hold no seat (spec 031).
    create_list(:invitation, 49, account: account, accepted_at: Time.current)

    expect(invite("a@example.org, b@example.org").error).to eq(:rate_limited)
    expect(invite("a@example.org").error).to be_nil
  end

  describe "seats (spec 031)" do
    let(:team) { create(:account, :team) }
    let!(:owner) { create(:membership, account: team, role: "owner").user }

    def invite_to_team(emails, role: "member")
      described_class.new(account: team, inviter: owner, emails: emails, role: role).call
    end

    it "rejects the whole request when the seats do not fit, counting open invitations" do
      create(:invitation, account: team, role: "admin")

      result = invite_to_team("a@example.org, b@example.org")

      expect(result).to have_attributes(error: :no_seats, seats_left: 1)
      expect(team.invitations.count).to eq(1)
      expect(invite_to_team("a@example.org").error).to be_nil
    end

    it "frees a seat when an invitation is revoked, and counts notify-only seats apart" do
      invitation = create(:invitation, account: team, role: "member")
      create(:invitation, account: team, role: "member")
      expect(invite_to_team("a@example.org").error).to eq(:no_seats)

      invitation.update!(revoked_at: Time.current)
      expect(invite_to_team("a@example.org").error).to be_nil
      expect(invite_to_team("n@example.org", role: "notify_only").error).to be_nil
    end

    it "lets a refreshed invitation keep its seat" do
      create(:invitation, account: team, role: "member", email: "a@example.org")
      create(:invitation, account: team, role: "member")

      expect(invite_to_team("a@example.org").error).to be_nil
    end
  end
end
