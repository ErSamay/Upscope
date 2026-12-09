require "rails_helper"

RSpec.describe IncidentPolicy do
  let(:account) { create(:account) }
  let(:incident) { create(:incident, check: create(:check, account: account)) }

  def context_for(role, account: self.account)
    membership = build(:membership, role: role, account: account)
    UserContext.new(user: membership.user, account: account, membership: membership)
  end

  %w[owner admin member].each do |role|
    it "lets #{role} see incidents" do
      policy = described_class.new(context_for(role), incident)

      expect([ policy.index?, policy.show? ]).to all(be(true))
    end
  end

  it "denies notify_only" do
    policy = described_class.new(context_for("notify_only"), incident)

    expect([ policy.index?, policy.show? ]).to all(be(false))
  end

  it "denies an incident of another account" do
    expect(described_class.new(context_for("owner", account: create(:account)), incident).show?).to be(false)
  end

  it "never lets users create, change or delete incidents" do
    policy = described_class.new(context_for("owner"), incident)

    expect([ policy.create?, policy.update?, policy.destroy? ]).to all(be(false))
  end

  it "scopes to the current account" do
    mine = incident
    create(:incident)

    expect(described_class::Scope.new(context_for("owner"), Incident.all).resolve).to eq([ mine ])
  end
end
