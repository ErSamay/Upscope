require "rails_helper"

RSpec.describe MembershipPolicy do
  let(:account) { create(:account) }
  let!(:owner) { create(:membership, account: account, role: "owner") }
  let!(:admin) { create(:membership, account: account, role: "admin") }
  let!(:member) { create(:membership, account: account, role: "member") }

  def policy(actor, record)
    described_class.new(UserContext.new(user: actor.user, account: account, membership: actor), record)
  end

  it "lets an owner manage everyone else, make owners, and step down" do
    expect([ policy(owner, admin).update?, policy(owner, admin).destroy?, policy(owner, admin).make_owner? ]).to all(be(true))
    expect(policy(owner, owner).assignable_roles).to eq(%w[owner admin])
    expect(policy(owner, member).assignable_roles).to eq(%w[admin member notify_only])
    expect(policy(owner, owner).destroy?).to be(false)
  end

  it "lets an admin manage non-owners only, never giving the owner role" do
    expect(policy(admin, member).update?).to be(true)
    expect(policy(admin, owner).update?).to be(false)
    expect(policy(admin, owner).destroy?).to be(false)
    expect(policy(admin, member).make_owner?).to be(false)
    expect(policy(admin, admin).update?).to be(false)
  end

  it "lets a member only view and leave" do
    expect(policy(member, member).leave?).to be(true)
    expect(policy(member, member).update?).to be(false)
    expect(policy(member, admin).destroy?).to be(false)
    expect(described_class.new(UserContext.new(user: member.user, account: account, membership: member), Membership).index?).to be(true)
  end

  it "does nothing across accounts" do
    other = create(:membership)

    expect([ policy(owner, other).update?, policy(owner, other).destroy?, policy(owner, other).make_owner? ]).to all(be(false))
  end
end
