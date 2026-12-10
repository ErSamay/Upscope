require "rails_helper"

# == Schema Information
#
# Table name: invitations
# Database name: primary
#
#  id            :bigint           not null, primary key
#  accepted_at   :datetime
#  email         :string(254)      not null
#  expires_at    :datetime         not null
#  revoked_at    :datetime
#  role          :string           not null
#  token_digest  :string           not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  account_id    :bigint           not null
#  invited_by_id :bigint
#
# Indexes
#
#  index_invitations_on_account_id       (account_id)
#  index_invitations_on_invited_by_id    (invited_by_id)
#  index_invitations_on_token_digest     (token_digest) UNIQUE
#  index_invitations_one_open_per_email  (account_id,email) UNIQUE WHERE ((accepted_at IS NULL) AND (revoked_at IS NULL))
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#  fk_rails_...  (invited_by_id => users.id) ON DELETE => nullify
#
RSpec.describe Invitation do
  it "stores only a digest of the token and finds by the raw token" do
    invitation = build(:invitation)
    raw = invitation.generate_token
    invitation.save!

    expect(invitation.token_digest).not_to include(raw)
    expect(described_class.find_by_token(raw)).to eq(invitation)
    expect(described_class.find_by_token("nope")).to be_nil
    expect(invitation.expires_at).to be_within(1.minute).of(7.days.from_now)
  end

  it "seals the token for the mail job and opens it again" do
    sealed = described_class.seal("raw-token")

    expect(sealed).not_to include("raw-token")
    expect(described_class.unseal(sealed)).to eq("raw-token")
  end

  it "lowercases the email and never invites an owner" do
    expect(create(:invitation, email: " Ana@Example.ORG ").email).to eq("ana@example.org")
    expect(build(:invitation, role: "owner")).not_to be_valid
    expect(build(:invitation, email: "nope")).not_to be_valid
  end

  it "has scopes for open and expired invitations" do
    open = create(:invitation)
    expired = create(:invitation, expires_at: 1.minute.ago)
    create(:invitation, accepted_at: Time.current)
    create(:invitation, revoked_at: Time.current)

    expect(described_class.open).to eq([ open ])
    expect(described_class.expired).to eq([ expired ])
    expect(open).to be_usable
    expect(expired).not_to be_usable
  end

  it "allows one open invitation per email in a workspace" do
    invitation = create(:invitation)

    expect { create(:invitation, account: invitation.account, email: invitation.email) }.to raise_error(ActiveRecord::RecordNotUnique)
    invitation.update!(revoked_at: Time.current)
    expect(create(:invitation, account: invitation.account, email: invitation.email)).to be_persisted
  end
end
