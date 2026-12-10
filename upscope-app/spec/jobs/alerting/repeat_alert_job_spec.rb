require "rails_helper"

RSpec.describe Alerting::RepeatAlertJob do
  let(:check) { create(:check, name: "Shop") }
  let(:incident) { create(:incident, check: check, started_at: 2.hours.ago) }
  let(:channel) { create(:alert_channel, membership: create(:membership, account: check.account)) }
  let!(:link) { create(:check_alert_channel, check: check, alert_channel: channel, repeat_minutes: 30) }

  before { create(:alert_delivery, incident: incident, alert_channel: channel, account: check.account, status: "sent") }

  it "sends the reminder inline and schedules the next one" do
    expect { described_class.perform_now(incident.id, channel.id, 1) }
      .to change(ActionMailer::Base.deliveries, :size).by(1)
      .and have_enqueued_job(described_class).with(incident.id, channel.id, 2)

    expect(ActionMailer::Base.deliveries.last.subject).to eq("[Down] Still down: Shop (for 2h)")
    expect(incident.events.alert_sent.sole.data).to include("sequence" => 1)
  end

  it "is safe to run twice" do
    described_class.perform_now(incident.id, channel.id, 1)

    expect { described_class.perform_now(incident.id, channel.id, 1) }.not_to change(AlertDelivery, :count)
  end

  {
    "the incident is resolved" => -> { incident.update!(resolved_at: Time.current, resolution: "recovered") },
    "the channel was unlinked" => -> { link.destroy! },
    "the rule says never" => -> { link.update!(repeat_minutes: 0) },
    "the channel no longer wants down alerts" => -> { channel.update!(notify_down: false) },
    "the channel is disabled" => -> { channel.disable!("gone") }
  }.each do |reason, stop|
    it "stops when #{reason}" do
      instance_exec(&stop)

      expect { described_class.perform_now(incident.id, channel.id, 1) }.not_to change(AlertDelivery, :count)
    end
  end

  it "stops when the incident is gone" do
    expect { described_class.perform_now(-1, channel.id, 1) }.not_to change(AlertDelivery, :count)
  end
end
