require "rails_helper"

RSpec.describe Alerting::Dispatch do
  let(:check) { create(:check) }
  let(:incident) { create(:incident, check: check) }

  def channel(**attrs)
    create(:alert_channel, membership: create(:membership, account: check.account), **attrs).tap do |c|
      CheckAlertChannel.create!(check: check, alert_channel: c)
    end
  end

  it "creates a row and enqueues a job per wanted channel" do
    wanted = channel
    channel(notify_down: false)
    create(:alert_channel, membership: create(:membership, account: check.account)) # not on this check

    expect { described_class.new(source: incident, event: :down).call }.to have_enqueued_job(Alerting::DeliverAlertJob).exactly(1).times

    expect(AlertDelivery.sole).to have_attributes(incident_id: incident.id, alert_channel_id: wanted.id, event: "down",
                                                  sequence: 0, status: "pending", account_id: check.account_id)
  end

  it "respects notify_up" do
    channel(notify_up: false)

    expect(described_class.new(source: incident, event: :up).call).to eq([])
    expect(AlertDelivery.count).to eq(0)
  end

  it "is safe to repeat" do
    channel
    described_class.new(source: incident, event: :down).call

    expect { described_class.new(source: incident, event: :down).call }.not_to have_enqueued_job(Alerting::DeliverAlertJob)
    expect(AlertDelivery.count).to eq(1)
  end

  it "does nothing without channels" do
    expect { described_class.new(source: incident, event: :down).call }.not_to have_enqueued_job
  end

  it "rejects an unknown event" do
    expect { described_class.new(source: incident, event: :sideways) }.to raise_error(ArgumentError)
  end
  describe "expiry reminders (spec 015)" do
    let(:reminder) { create(:expiry_reminder) }
    let!(:wanted) do
      create(:alert_channel, membership: create(:membership, account: reminder.account)).tap do |channel|
        create(:check_alert_channel, check: reminder.check, alert_channel: channel)
      end
    end

    it "creates one delivery per channel that wants expiry alerts, once" do
      quiet = create(:alert_channel, membership: create(:membership, account: reminder.account), notify_expiry: false)
      create(:check_alert_channel, check: reminder.check, alert_channel: quiet)

      expect { described_class.new(source: reminder, event: :ssl_expiry).call }.to have_enqueued_job(Alerting::DeliverAlertJob).once
      expect(described_class.new(source: reminder, event: :ssl_expiry).call).to eq([])
      expect(AlertDelivery.sole).to have_attributes(expiry_reminder: reminder, incident: nil, alert_channel: wanted, event: "ssl_expiry")
    end
  end
  describe "delay (spec 019)" do
    it "schedules a delayed down alert from when the incident opened, and writes the timeline" do
      delayed = channel
      immediate = channel
      CheckAlertChannel.find_by!(alert_channel: delayed).update!(delay_minutes: 5)
      due = incident.created_at + 5.minutes

      expect { described_class.new(source: incident, event: :down).call }
        .to have_enqueued_job(Alerting::DeliverAlertJob).at(due).exactly(:once)
        .and have_enqueued_job(Alerting::DeliverAlertJob).exactly(2).times

      expect(AlertDelivery.find_by!(alert_channel: delayed).deliver_after).to be_within(1.second).of(due)
      expect(AlertDelivery.find_by!(alert_channel: immediate).deliver_after).to be_nil
      event = incident.events.alert_delayed.sole
      expect(event.data).to include("channel_name" => delayed.name, "delay_minutes" => 5)
    end

    it "does not delay up alerts" do
      CheckAlertChannel.find_by!(alert_channel: channel).update!(delay_minutes: 5)

      described_class.new(source: incident, event: :up).call

      expect(AlertDelivery.sole.deliver_after).to be_nil
    end
  end
end
