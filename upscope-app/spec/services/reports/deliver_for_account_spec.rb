require "rails_helper"

RSpec.describe Reports::DeliverForAccount do
  let(:owner) { create(:user, :with_account) }
  let(:account) { owner.accounts.sole }
  let(:month) { Date.new(2026, 11, 1) }

  before { create(:check, account: account, created_at: Time.zone.parse("2026-10-01")) }

  it "mails confirmed owners, admins and members who keep reports on, once per month" do
    create(:membership, account: account, role: "member")
    create(:membership, account: account, role: "notify_only")
    create(:membership, account: account, role: "admin", user: create(:user, monthly_report_enabled: false))
    create(:membership, account: account, role: "member", user: create(:user, :unconfirmed))
    ActionMailer::Base.deliveries.clear # the unconfirmed user's confirmation email

    expect(described_class.new(account, month: month).call).to eq(2)
    expect(ActionMailer::Base.deliveries.size).to eq(2)
    expect(account.report_deliveries.sole).to have_attributes(month: month, recipients_count: 2)

    expect(described_class.new(account, month: month).call).to be_nil
    expect(ActionMailer::Base.deliveries.size).to eq(2)
  end

  it "gives a user created before reports an unsubscribe token" do
    owner.update_column(:report_unsubscribe_token, nil)

    described_class.new(account, month: month).call

    expect(owner.reload.report_unsubscribe_token).to be_present
  end
end
