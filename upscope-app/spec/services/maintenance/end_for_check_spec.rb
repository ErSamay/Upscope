require "rails_helper"

RSpec.describe Maintenance::EndForCheck do
  it "makes the check due now as not checked yet, and closes the period" do
    check = create(:check, status: "maintenance", next_check_at: 1.hour.from_now)
    period = create(:check_maintenance, check: check)

    freeze_time do
      expect(described_class.new(check).call).to be(true)
      expect(check.reload).to have_attributes(status: "pending", next_check_at: Time.current)
      expect(period.reload.ended_at).to eq(Time.current)
    end
  end

  it "does nothing for a check not in maintenance" do
    check = create(:check, status: "up")

    expect(described_class.new(check).call).to be(false)
    expect(check.reload.status).to eq("up")
  end
end
