require "rails_helper"

RSpec.describe Reports::SendMonthlyReportsJob do
  let(:owner) { create(:user, :with_account) }
  let!(:account) { owner.accounts.sole.tap { it.update!(timezone: "America/New_York") } }

  before { create(:check, account: account) }

  it "sends on the 1st from 09:00 in the workspace timezone, once" do
    zone = ActiveSupport::TimeZone["America/New_York"]

    expect { described_class.perform_now(now: zone.local(2026, 12, 1, 8, 55)) }.not_to change(ReportDelivery, :count)
    expect { described_class.perform_now(now: zone.local(2026, 11, 30, 23)) }.not_to change(ReportDelivery, :count)

    described_class.perform_now(now: zone.local(2026, 12, 1, 9, 5))
    expect(account.report_deliveries.sole.month).to eq(Date.new(2026, 11, 1))

    # A later run the same day, for example after downtime at 09:00, sends nothing more.
    expect { described_class.perform_now(now: zone.local(2026, 12, 1, 14, 5)) }.not_to change(ReportDelivery, :count)
  end

  it "still sends later the same day when 09:00 was missed" do
    zone = ActiveSupport::TimeZone["America/New_York"]

    described_class.perform_now(now: zone.local(2026, 12, 1, 17, 5))

    expect(account.report_deliveries.count).to eq(1)
  end

  it "skips workspaces without monitors" do
    create(:user, :with_account)

    described_class.perform_now(now: ActiveSupport::TimeZone["America/New_York"].local(2026, 12, 1, 9, 5))

    expect(ReportDelivery.pluck(:account_id)).to eq([ account.id ])
  end
end
