require "rails_helper"

RSpec.describe Monitoring::PauseCheck do
  let(:check) { create(:check, status: "up", consecutive_failures: 0) }

  it "pauses and opens a pause row" do
    freeze_time do
      expect(described_class.new(check).call).to be(true)

      expect(check.reload).to have_attributes(status: "paused", status_changed_at: Time.current, consecutive_failures: 0,
                                              first_failure_at: nil)
      expect(check.pauses.sole).to have_attributes(started_at: Time.current, ended_at: nil)
    end
  end

  it "resolves an open incident as paused without an up alert" do
    check.update_columns(status: "down", consecutive_failures: 3, first_failure_at: 5.minutes.ago)
    incident = create(:incident, check: check)
    channel = create(:alert_channel, membership: create(:membership, account: check.account))
    CheckAlertChannel.create!(check: check, alert_channel: channel)

    expect { described_class.new(check).call }.not_to have_enqueued_job(Alerting::DeliverAlertJob)
    expect(incident.reload).to have_attributes(resolution: "paused")
    expect(check.reload).to have_attributes(consecutive_failures: 0, first_failure_at: nil)
    expect(AlertDelivery.count).to eq(0)
  end

  it "broadcasts the row" do
    expect(Turbo::StreamsChannel).to receive(:broadcast_replace_later_to)

    described_class.new(check).call
  end

  it "ends the maintenance period of a check in maintenance (spec 024)" do
    check = create(:check, status: "maintenance")
    period = create(:check_maintenance, check: check)

    described_class.new(check).call

    expect(check.reload.status).to eq("paused")
    expect(period.reload.ended_at).to be_present
  end

  it "is safe to repeat" do
    described_class.new(check).call

    expect(described_class.new(check.reload).call).to be(false)
    expect(check.pauses.count).to eq(1)
  end
end
