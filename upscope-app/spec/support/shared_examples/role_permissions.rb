# The roles table of spec 026, applied to one policy. Needs `let(:account)` and `let(:record)` (a record of
# `account`, or a class). Each role gets one example; actions must all be allowed for the roles in `allowed`
# and all denied for the others, and for a user with no membership.
#
#   it_behaves_like "role permissions", actions: %i[create? update?], allowed: %w[owner admin]
RSpec.shared_examples "role permissions" do |actions:, allowed:|
  %w[owner admin member notify_only].each do |role|
    it "#{allowed.include?(role) ? 'allows' : 'denies'} #{role}: #{actions.join(' ')}" do
      membership = build(:membership, role: role, account: account)
      policy = described_class.new(UserContext.new(user: membership.user, account: account, membership: membership), record)

      expect(actions.index_with { policy.public_send(it) }).to eq(actions.index_with { allowed.include?(role) })
    end
  end

  it "denies a user with no membership: #{actions.join(' ')}" do
    policy = described_class.new(UserContext.new(user: build(:user), account: nil, membership: nil), record)

    expect(actions.map { policy.public_send(it) }).to all(be(false))
  end
end
