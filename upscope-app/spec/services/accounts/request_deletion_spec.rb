require "rails_helper"

RSpec.describe Accounts::RequestDeletion do
  let(:user) { create(:user, :with_account) }
  let(:account) { user.accounts.sole }

  it "checks the password, then emails a 1 hour link" do
    expect(described_class.new(user: user, password: "wrong").call.error).to eq(:password)

    expect { described_class.new(user: user, password: "password123").call }
      .to have_enqueued_mail(DeletionMailer, :confirm)
    expect(user.deletion_requests.sole).to have_attributes(account_id: nil)
    expect(user.deletion_requests.sole.expires_at).to be_within(1.minute).of(1.hour.from_now)
  end

  it "blocks the only owner of a workspace with other members" do
    create(:membership, account: account, role: "member")

    expect(described_class.new(user: user, password: "password123").call.error).to eq(:transfer_ownership)

    create(:membership, account: account, role: "owner")
    expect(described_class.new(user: user, password: "password123").call.error).to be_nil
  end

  it "needs the workspace name typed for a workspace" do
    expect(described_class.new(user: user, password: "password123", account: account, confirm_name: "nope").call.error).to eq(:name)
    expect(described_class.new(user: user, password: "password123", account: account, confirm_name: account.name).call.error).to be_nil
    expect(user.deletion_requests.sole.account).to eq(account)
  end
end
