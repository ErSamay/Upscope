require "rails_helper"

RSpec.describe Check::Settings::Heartbeat, type: :model do
  it "defaults to 5 minutes and accepts the listed grace periods only" do
    expect(described_class.new.grace_seconds).to eq(300)
    expect(described_class.permitted).to eq(%i[grace_seconds])
    described_class::GRACE_PERIODS.each { |value| expect(described_class.new(grace_seconds: value.to_s)).to be_valid }
    [ 0, 30, 120, 7200 ].each { |value| expect(described_class.new(grace_seconds: value)).not_to be_valid }
  end
end
