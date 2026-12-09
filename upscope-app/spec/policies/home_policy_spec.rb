require "rails_helper"

RSpec.describe HomePolicy do
  def policy_for(role)
    membership = build(:membership, role: role)
    described_class.new(UserContext.new(user: membership.user, account: membership.account, membership: membership), :home)
  end

  %w[owner admin member].each do |role|
    it "lets #{role} see the home" do
      expect(policy_for(role).show?).to be(true)
    end
  end

  it "denies notify_only" do
    expect(policy_for("notify_only").show?).to be(false)
  end

  it "denies a context without membership" do
    expect(described_class.new(UserContext.new(user: nil, account: nil, membership: nil), :home).show?).to be(false)
  end
end
