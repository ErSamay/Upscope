require "rails_helper"

RSpec.describe Maintenance::StartForCheck do
  let(:check) { create(:check, status: "down", consecutive_failures: 3, first_failure_at: 5.minutes.ago) }
  let(:window) { create(:maintenance_window, account: check.account) }

  it "moves the check into maintenance and resolves its incident with no up alert" do
    incident = create(:incident, check: check)
    expect(Alerting::Dispatch).not_to receive(:new)

    expect(described_class.new(check, window_id: window.id).call).to be(true)

    expect(check.reload).to have_attributes(status: "maintenance", consecutive_failures: 0, first_failure_at: nil)
    expect(check.maintenances.open.sole.maintenance_window).to eq(window)
    expect(incident.reload).to have_attributes(resolution: "maintenance")
  end

  it "leaves a paused check alone, and does nothing twice" do
    paused = create(:check, status: "paused")
    expect(described_class.new(paused).call).to be(false)
    expect(paused.reload.status).to eq("paused")

    described_class.new(check).call
    expect(described_class.new(check).call).to be(false)
    expect(check.maintenances.count).to eq(1)
  end
end
