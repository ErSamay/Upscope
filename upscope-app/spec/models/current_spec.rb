require "rails_helper"

RSpec.describe Current do
  it "has user, account and membership, and resets them" do
    membership = build(:membership)
    described_class.user = membership.user
    described_class.account = membership.account
    described_class.membership = membership

    expect([ described_class.user, described_class.account, described_class.membership ])
      .to eq([ membership.user, membership.account, membership ])

    described_class.reset
    expect([ described_class.user, described_class.account, described_class.membership ]).to all(be_nil)
  end
end
