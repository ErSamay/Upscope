require "rails_helper"

RSpec.describe Accounts::DestroyUser do
  include ActiveJob::TestHelper

  let(:user) { create(:user, :with_account) }
  let!(:solo) { user.accounts.sole }

  it "deletes workspaces where the user is alone, leaves shared ones, and deletes the user" do
    shared = create(:account)
    create(:membership, account: shared, role: "owner")
    create(:membership, account: shared, user: user, role: "member")
    create(:check, account: solo)

    perform_enqueued_jobs { expect(described_class.new(user).call).to be(true) }

    expect(User.exists?(user.id)).to be(false)
    expect(Account.exists?(solo.id)).to be(false)
    expect(Account.exists?(shared.id)).to be(true)
    expect(shared.memberships.count).to eq(1)
  end

  it "refuses when the user became the only owner of a shared workspace" do
    create(:membership, account: solo, role: "member")

    expect(described_class.new(user).call).to be(false)
    expect(User.exists?(user.id)).to be(true)
  end
end
