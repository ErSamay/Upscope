require "rails_helper"

RSpec.describe Alerting::DeliverAlertJob do
  let(:delivery) { create(:alert_delivery) }

  it "runs on the alerts queue" do
    expect(described_class.new(1).queue_name).to eq("alerts")
  end

  it "delivers" do
    expect { described_class.perform_now(delivery.id) }.to change(ActionMailer::Base.deliveries, :size).by(1)
  end

  it "retries a delivery error, then marks the row failed after 5 attempts" do
    allow(AlertMailer).to receive(:down).and_raise(Errno::ECONNREFUSED)

    perform_enqueued_jobs { described_class.perform_later(delivery.id) }

    expect(delivery.reload).to have_attributes(status: "failed", attempts: 5)
    expect(delivery.error_message).to include("Connection refused")
    expect(delivery.incident.events.pluck(:kind)).to eq([ "alert_failed" ])
  end

  it "discards a deleted delivery" do
    expect { described_class.perform_now(-1) }.not_to raise_error
  end
end
