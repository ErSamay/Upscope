require "rails_helper"

RSpec.describe CheckPolicy do
  let(:account) { create(:account) }
  let(:check) { create(:check, account: account) }

  def context_for(role, account: self.account)
    membership = build(:membership, role: role, account: account)
    UserContext.new(user: membership.user, account: account, membership: membership)
  end

  %w[owner admin member].each do |role|
    it "lets #{role} manage monitors" do
      policy = described_class.new(context_for(role), check)

      expect(%i[index? new? create? edit? update? destroy?].map { |action| policy.public_send(action) }).to all(be(true))
    end
  end

  it "denies notify_only" do
    policy = described_class.new(context_for("notify_only"), check)

    expect(%i[index? create? update? destroy?].map { |action| policy.public_send(action) }).to all(be(false))
  end

  it "denies a monitor of another account" do
    policy = described_class.new(context_for("owner", account: create(:account)), check)

    expect([ policy.edit?, policy.update?, policy.destroy? ]).to all(be(false))
  end

  it "scopes to the current account" do
    mine = check
    create(:check)

    expect(described_class::Scope.new(context_for("owner"), Check.all).resolve).to eq([ mine ])
  end
end
