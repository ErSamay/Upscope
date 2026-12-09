require "rails_helper"

RSpec.describe Alerting::SyncCheckChannels do
  let(:check) { create(:check) }
  let(:mine) { Array.new(2) { create(:alert_channel, membership: create(:membership, account: check.account)) } }
  let(:foreign) { create(:alert_channel) }

  it "sets the channels" do
    described_class.new(check, [ mine.first.id.to_s, "" ]).call

    expect(check.reload.alert_channels).to eq([ mine.first ])
  end

  it "replaces and clears" do
    described_class.new(check, mine.map(&:id)).call
    described_class.new(check, [ mine.last.id ]).call
    expect(check.reload.alert_channels).to eq([ mine.last ])

    described_class.new(check, [ "" ]).call
    expect(check.reload.alert_channels).to be_empty
  end

  it "ignores foreign, unknown and junk ids" do
    result = described_class.new(check, [ foreign.id, 0, "abc", "1; DROP TABLE checks", mine.first.id ]).call

    expect(result).to eq([ mine.first.id ])
    expect(check.reload.alert_channels).to eq([ mine.first ])
  end
end
