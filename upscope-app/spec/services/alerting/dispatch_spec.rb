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

    expect { described_class.new(incident, :down).call }.to have_enqueued_job(Alerting::DeliverAlertJob).exactly(1).times

    expect(AlertDelivery.sole).to have_attributes(incident_id: incident.id, alert_channel_id: wanted.id, event: "down",
                                                  sequence: 0, status: "pending", account_id: check.account_id)
  end

  it "respects notify_up" do
    channel(notify_up: false)

    expect(described_class.new(incident, :up).call).to eq([])
    expect(AlertDelivery.count).to eq(0)
  end

  it "is safe to repeat" do
    channel
    described_class.new(incident, :down).call

    expect { described_class.new(incident, :down).call }.not_to have_enqueued_job(Alerting::DeliverAlertJob)
    expect(AlertDelivery.count).to eq(1)
  end

  it "does nothing without channels" do
    expect { described_class.new(incident, :down).call }.not_to have_enqueued_job
  end

  it "rejects an unknown event" do
    expect { described_class.new(incident, :sideways) }.to raise_error(ArgumentError)
  end
end
