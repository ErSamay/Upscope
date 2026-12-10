require "rails_helper"

RSpec.describe Alerting::StormGuard do
  let(:account) { create(:account, storm_protection_enabled: true, storm_threshold_value: 3, storm_window_seconds: 300) }
  let(:channel) { create(:alert_channel, membership: create(:membership, account: account)) }

  # An incident on a new monitor linked to the shared channel, opened `ago` before now.
  def incident(ago: 0)
    check = create(:check, account: account)
    create(:check_alert_channel, check: check, alert_channel: channel)
    create(:incident, check: check, created_at: ago.seconds.ago)
  end

  it "does nothing when protection is off" do
    account.update!(storm_protection_enabled: false)
    3.times { incident }

    expect(described_class.new(incident).call).to eq(:normal)
    expect(AlertStorm.count).to eq(0)
  end

  it "alerts normally below the threshold, counting only the window" do
    incident(ago: 400)
    incident(ago: 100)

    expect(described_class.new(incident).call).to eq(:normal)
    expect(AlertStorm.count).to eq(0)
  end

  it "opens a storm at the threshold, attaches the window's incidents and sends one storm alert per channel" do
    old = incident(ago: 400)
    first = incident(ago: 200)
    incident(ago: 60)
    third = incident

    result = nil
    expect { result = described_class.new(third).call }.to have_enqueued_job(Alerting::DeliverAlertJob).exactly(:once)

    storm = AlertStorm.sole
    expect(result).to eq(:suppressed)
    expect(storm).to have_attributes(incidents_count: 3, ended_at: nil)
    expect(storm.started_at).to be_within(1.second).of(first.created_at)
    expect(storm.incidents).not_to include(old)
    expect(AlertDelivery.sole).to have_attributes(alert_storm_id: storm.id, alert_channel_id: channel.id, event: "storm_started")
  end

  it "joins the active storm" do
    storm = create(:alert_storm, account: account, incidents_count: 5, last_incident_at: 2.minutes.ago)
    joined = incident

    expect(described_class.new(joined).call).to eq(:suppressed)
    expect(joined.reload.alert_storm).to eq(storm)
    expect(storm.reload.incidents_count).to eq(6)
    expect(storm.last_incident_at).to be_within(1.second).of(Time.current)
    expect(described_class.new(joined).call).to eq(:suppressed)
    expect(storm.reload.incidents_count).to eq(6)
  end

  it "counts a percent of the active monitors" do
    account.update!(storm_threshold_type: "percent", storm_threshold_value: 10)
    create_list(:check, 10, account: account)
    create(:check, account: account, status: "paused")
    incident

    # 12 active monitors (10 + 2 with incidents): 10% rounds up to 2.
    expect(described_class.new(incident).call).to eq(:suppressed)
  end

  it "sends no storm alert to a channel linked only to monitors outside the storm" do
    outside = create(:alert_channel, membership: create(:membership, account: account))
    create(:check_alert_channel, check: create(:check, account: account), alert_channel: outside)
    2.times { incident }
    described_class.new(incident).call

    expect(AlertDelivery.pluck(:alert_channel_id)).to eq([ channel.id ])
  end
end
