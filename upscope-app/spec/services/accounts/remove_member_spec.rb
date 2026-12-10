require "rails_helper"

RSpec.describe Accounts::RemoveMember do
  let(:owner) { create(:membership, role: "owner") }

  it "removes the membership and its email channel and keeps the user" do
    member = create(:membership, account: owner.account, role: "member")
    create(:alert_channel, membership: member, account: owner.account)

    expect(described_class.new(member).call).to be(true)
    expect(AlertChannel.where(membership_id: member.id)).to be_empty
    expect(User.exists?(member.user_id)).to be(true)
  end

  it "refuses to remove the last owner" do
    expect(described_class.new(owner).call).to be(false)
    expect(owner.errors.full_messages).to eq([ "A workspace needs at least one owner." ])
  end
end
