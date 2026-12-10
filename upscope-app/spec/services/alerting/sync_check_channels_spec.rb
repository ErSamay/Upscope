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
  describe "rules (spec 019)" do
    it "saves allowed rules, updates them, and ignores other values and foreign ids" do
      first, second = mine
      rules = { first.id.to_s => { "delay_minutes" => "5", "repeat_minutes" => "30" }, second.id.to_s => { "delay_minutes" => "7" },
                foreign.id.to_s => { "delay_minutes" => "5" } }

      described_class.new(check, [ first.id, second.id, foreign.id ], rules: rules).call
      expect(check.check_alert_channels.order(:alert_channel_id).pluck(:alert_channel_id, :delay_minutes, :repeat_minutes))
        .to eq([ [ first.id, 5, 30 ], [ second.id, 0, 0 ] ])

      described_class.new(check, [ first.id ], rules: { first.id.to_s => { "delay_minutes" => "0", "repeat_minutes" => "60" } }).call
      expect(check.check_alert_channels.sole).to have_attributes(delay_minutes: 0, repeat_minutes: 60)
    end
  end
end
