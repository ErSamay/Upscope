require "rails_helper"

RSpec.describe ApplicationPolicy do
  let(:membership) { build(:membership, role: "owner") }
  let(:context) { UserContext.new(user: membership.user, account: membership.account, membership: membership) }
  let(:policy) { described_class.new(context, Object.new) }

  %i[index? show? create? new? update? edit? destroy?].each do |action|
    it "denies #{action} by default" do
      expect(policy.public_send(action)).to be(false)
    end
  end

  it "requires every resource to define its own scope" do
    expect { described_class::Scope.new(context, Account.all).resolve }.to raise_error(NotImplementedError)
  end
end
