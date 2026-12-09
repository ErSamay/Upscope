require "rails_helper"

RSpec.describe Alerting::Deliver do
  let(:delivery) { create(:alert_delivery) }
  let(:address) { delivery.alert_channel.email_address }

  it "sends the email, marks the row sent and writes the timeline event" do
    freeze_time do
      expect { described_class.new(delivery).call }.to change(ActionMailer::Base.deliveries, :size).by(1)

      expect(delivery.reload).to have_attributes(status: "sent", sent_at: Time.current, attempts: 1)
      expect(delivery.incident.events.sole).to have_attributes(kind: "alert_sent",
                                                               data: { "channel_name" => address, "event" => "down" })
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
                                                             data: { "channel_name" => address, "event" => "down", "error" => "SMTP down" })
  end
end
