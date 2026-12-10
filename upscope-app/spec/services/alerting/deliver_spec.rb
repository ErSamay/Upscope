require "rails_helper"

RSpec.describe Alerting::Deliver do
  let(:delivery) { create(:alert_delivery) }
  let(:address) { delivery.alert_channel.email_address }

  it "sends the email, marks the row sent and writes the timeline event" do
    freeze_time do
      expect { described_class.new(delivery).call }.to change(ActionMailer::Base.deliveries, :size).by(1)

      expect(delivery.reload).to have_attributes(status: "sent", sent_at: Time.current, attempts: 1)
      expect(delivery.incident.events.sole).to have_attributes(kind: "alert_sent",
                                                               data: { "channel_kind" => "email", "channel_name" => address, "event" => "down", "sequence" => 0 })
    end
  end

  it "skips an unconfirmed user without an event" do
    delivery.alert_channel.membership.user.update_columns(confirmed_at: nil)

    expect { described_class.new(delivery).call }.not_to change(ActionMailer::Base.deliveries, :size)
    expect(delivery.reload).to have_attributes(status: "skipped", error_message: "Email not confirmed", attempts: 0)
    expect(IncidentEvent.count).to eq(0)
  end

  it "saves the error and raises again on failure" do
    allow(AlertMailer).to receive(:down).and_raise(Net::SMTPServerBusy, "421 try later")

    expect { described_class.new(delivery).call }.to raise_error(Alerting::DeliveryError, /421 try later/)
    expect(delivery.reload).to have_attributes(status: "pending", attempts: 1, error_message: "Net::SMTPServerBusy: 421 try later")
  end

  it "does not rescue bugs" do
    allow(AlertMailer).to receive(:down).and_raise(NoMethodError)

    expect { described_class.new(delivery).call }.to raise_error(NoMethodError)
  end

  it "does nothing for a row that is not pending" do
    delivery.update!(status: "sent")

    expect { described_class.new(delivery).call }.not_to change(ActionMailer::Base.deliveries, :size)
    expect(delivery.reload.attempts).to eq(0)
  end

  it "marks a row failed with a timeline event" do
    described_class.mark_failed(delivery, Alerting::DeliveryError.new("SMTP down"))

    expect(delivery.reload).to have_attributes(status: "failed", error_message: "SMTP down")
    expect(delivery.incident.events.sole).to have_attributes(kind: "alert_failed",
                                                             data: { "channel_kind" => "email", "channel_name" => address, "event" => "down", "error" => "SMTP down" })
  end
  describe "chat channels (spec 017)" do
    let(:incident) { create(:incident) }
    let(:channel) { create(:alert_channel, :slack, account: incident.account) }
    let(:delivery) { create(:alert_delivery, incident: incident, alert_channel: channel, account: incident.account) }

    before { stub_dns("hooks.slack.com" => "52.1.2.3") }

    it "sends to Slack and names the kind on the timeline" do
      stub_request(:post, channel.webhook_url).to_return(status: 200, body: "ok")

      described_class.new(delivery).call

      expect(delivery.reload.status).to eq("sent")
      expect(incident.events.sole.data).to include("channel_kind" => "slack", "channel_name" => "Ops Slack")
    end

    it "disables the channel when the webhook is gone, and does not retry" do
      stub_request(:post, channel.webhook_url).to_return(status: 404, body: "no_service")

      expect { described_class.new(delivery).call }.not_to raise_error

      expect(delivery.reload).to have_attributes(status: "failed", error_message: "Slack says this webhook no longer exists (404)")
      expect(channel.reload).to have_attributes(state: :disabled, disabled_reason: "Slack says this webhook no longer exists (404)")
      expect(incident.events.sole).to have_attributes(kind: "alert_failed")
    end

    it "skips a delivery to a channel disabled meanwhile" do
      channel.disable!("gone")

      described_class.new(delivery).call

      expect(delivery.reload).to have_attributes(status: "skipped", error_message: "Channel is disabled or not connected")
    end
  end
  describe "delay and repeat (spec 019)" do
    let(:check) { create(:check) }
    let(:incident) { create(:incident, check: check) }
    let(:channel) { create(:alert_channel, membership: create(:membership, account: check.account)) }
    let!(:link) { create(:check_alert_channel, check: check, alert_channel: channel) }

    def delivery(event: "down", sequence: 0, status: "pending")
      create(:alert_delivery, incident: incident, alert_channel: channel, account: check.account, event: event, sequence: sequence, status: status)
    end

    it "cancels a down alert whose incident ended, with a timeline event for the first one only" do
      incident.update!(resolved_at: Time.current, resolution: "recovered")
      first = delivery
      reminder = delivery(sequence: 2)

      described_class.new(first).call
      described_class.new(reminder).call

      expect([ first.reload.status, reminder.reload.status ]).to eq(%w[cancelled cancelled])
      expect(incident.events.pluck(:kind)).to eq([ "alert_cancelled" ])
      expect(ActionMailer::Base.deliveries).to be_empty
    end

    it "skips an up alert when no first down alert was sent to the channel" do
      up = delivery(event: "up")

      described_class.new(up).call

      expect(up.reload).to have_attributes(status: "skipped", error_message: "No down alert was sent")
      expect(incident.events).to be_empty

      delivery(status: "sent")
      second = create(:alert_delivery, incident: create(:incident, :resolved, check: create(:check, account: check.account)),
                                       alert_channel: channel, account: check.account, event: "up")
      expect { described_class.new(second).call }.not_to change(ActionMailer::Base.deliveries, :size)
    end

    it "sends the up alert after a sent down alert" do
      delivery(status: "sent")
      incident.update!(resolved_at: Time.current, resolution: "recovered")

      expect { described_class.new(delivery(event: "up")).call }.to change(ActionMailer::Base.deliveries, :size).by(1)
    end

    it "schedules the next reminder after a down alert, up to 48" do
      link.update!(repeat_minutes: 30)

      expect { described_class.new(delivery).call }
        .to have_enqueued_job(Alerting::RepeatAlertJob).with(incident.id, channel.id, 1).at(a_value_within(1.second).of(30.minutes.from_now))
      expect { described_class.new(delivery(sequence: 48)).call }.not_to have_enqueued_job(Alerting::RepeatAlertJob)
    end

    it "does not schedule reminders without a repeat rule" do
      expect { described_class.new(delivery).call }.not_to have_enqueued_job(Alerting::RepeatAlertJob)
    end
  end
  describe "alert storms (spec 020)" do
    let(:check) { create(:check) }
    let(:storm) { create(:alert_storm, account: check.account) }
    let(:incident) { create(:incident, check: check, alert_storm: storm) }
    let(:channel) { create(:alert_channel, membership: create(:membership, account: check.account)) }
    let!(:link) { create(:check_alert_channel, check: check, alert_channel: channel, repeat_minutes: 10) }

    def delivery(event: "down", sequence: 0)
      create(:alert_delivery, incident: incident, alert_channel: channel, account: check.account, event: event, sequence: sequence)
    end

    it "suppresses delayed and repeated down alerts during the storm, and keeps the reminder schedule" do
      [ delivery, delivery(sequence: 3) ].each do |row|
        expect { described_class.new(row).call }.to have_enqueued_job(Alerting::RepeatAlertJob)

        expect(row.reload).to have_attributes(status: "skipped", error_message: "Suppressed by alert storm protection")
      end
      expect(incident.events.pluck(:kind)).to eq(%w[alert_suppressed alert_suppressed])
      expect(ActionMailer::Base.deliveries).to be_empty
    end

    it "suppresses the up alert while the storm is active, and sends it after the storm without a sent down alert" do
      incident.update!(resolved_at: Time.current, resolution: "recovered")
      during = delivery(event: "up")
      described_class.new(during).call
      expect(during.reload.status).to eq("skipped")

      storm.update!(ended_at: Time.current)
      other = create(:incident, :resolved, check: create(:check, account: check.account), alert_storm: storm)
      after = create(:alert_delivery, incident: other, alert_channel: channel, account: check.account, event: "up")

      expect { described_class.new(after).call }.to change(ActionMailer::Base.deliveries, :size).by(1)
      expect(after.reload.status).to eq("sent")
    end
  end
end
