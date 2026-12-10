require "rails_helper"

RSpec.describe Accounts::ChangeRole do
  let(:owner) { create(:membership, role: "owner") }

  it "changes a role" do
    member = create(:membership, account: owner.account, role: "member")

    expect(described_class.new(membership: member, role: "admin").call).to be(true)
    expect(member.reload.role).to eq("admin")
  end

  it "refuses to demote the last owner" do
    expect(described_class.new(membership: owner, role: "admin").call).to be(false)
    expect(owner.errors.full_messages).to eq([ "A workspace needs at least one owner." ])
  end
end
