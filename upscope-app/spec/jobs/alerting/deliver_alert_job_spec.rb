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
  describe "provider waits (spec 017)" do
    let(:channel) { create(:alert_channel, :slack, account: delivery.account) }

    before do
      delivery.update!(alert_channel: channel)
      stub_dns("hooks.slack.com" => "52.1.2.3")
    end

    it "waits as long as the provider asked, capped at 10 minutes" do
      stub_request(:post, channel.webhook_url).to_return({ status: 429, headers: { "Retry-After" => "3" } },
                                                         { status: 429, headers: { "Retry-After" => "3600" } })

      expect { described_class.perform_now(delivery.id) }.to have_enqueued_job(described_class).at(a_value_within(1.second).of(3.seconds.from_now))
      expect { described_class.perform_now(delivery.id) }.to have_enqueued_job(described_class).at(a_value_within(1.second).of(10.minutes.from_now))
    end

    it "fails at once on a permanent error" do
      stub_request(:post, channel.webhook_url).to_return(status: 400, body: "invalid_payload")

      expect { described_class.perform_now(delivery.id) }.not_to have_enqueued_job(described_class)
      expect(delivery.reload).to have_attributes(status: "failed", attempts: 1, error_message: "Slack answered 400: invalid_payload")
    end
  end
end
