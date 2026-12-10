require "rails_helper"

RSpec.describe Alerting::CloseStormsJob do
  let(:account) { create(:account, storm_window_seconds: 300) }
  let(:channel) { create(:alert_channel, membership: create(:membership, account: account)) }
  let(:other_channel) { create(:alert_channel, membership: create(:membership, account: account)) }

  def storm(last_incident_ago, account: self.account)
    create(:alert_storm, account: account, last_incident_at: last_incident_ago.ago).tap do |storm|
      create(:alert_delivery, incident: nil, alert_storm: storm, alert_channel: channel, account: account, event: "storm_started", status: "sent")
    end
  end

  it "ends quiet storms only and sends the summary once to the channels that got the storm alert" do
    other_channel
    old = create(:alert_storm, account: account, last_incident_at: 2.hours.ago, ended_at: 1.hour.ago)
    quiet = storm(6.minutes)
    busy_account = create(:account)
    busy = create(:alert_storm, account: busy_account, last_incident_at: 1.minute.ago)

    expect { described_class.perform_now }.to have_enqueued_job(Alerting::DeliverAlertJob).exactly(:once)
    expect { described_class.perform_now }.not_to have_enqueued_job(Alerting::DeliverAlertJob)

    expect(quiet.reload.ended_at).to be_within(1.second).of(Time.current)
    expect(busy.reload.ended_at).to be_nil
    expect(old.reload.ended_at).to be_within(1.second).of(1.hour.ago)
    expect(AlertDelivery.where(event: "storm_ended").pluck(:alert_storm_id, :alert_channel_id)).to eq([ [ quiet.id, channel.id ] ])
  end

  it "keeps a storm that an incident joined within the window" do
    recent = storm(4.minutes)

    described_class.perform_now

    expect(recent.reload.ended_at).to be_nil
  end
end
