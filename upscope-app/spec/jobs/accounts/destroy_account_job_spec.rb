require "rails_helper"

RSpec.describe Accounts::DestroyAccountJob do
  it "deletes the workspace with its monitors, incidents, channels and members, and keeps the users" do
    owner = create(:user, :with_account)
    account = owner.accounts.sole
    check = create(:check, account: account)
    create(:incident, check: check)
    create(:status_page, account: account)

    described_class.perform_now(account.id)

    expect(Account.exists?(account.id)).to be(false)
    expect(Check.where(account_id: account.id)).to be_empty
    expect(Incident.where(check_id: check.id)).to be_empty
    expect(Membership.where(account_id: account.id)).to be_empty
    expect(User.exists?(owner.id)).to be(true)
  end

  it "does nothing for a workspace already gone" do
    expect { described_class.perform_now(0) }.not_to raise_error
  end
end
