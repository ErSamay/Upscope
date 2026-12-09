require "rails_helper"

RSpec.describe Checks::IntervalLabel do
  {
    30 => [ "Every 30 sec", "30 seconds" ],
    60 => [ "Every 1 min", "1 minute" ],
    120 => [ "Every 2 min", "2 minutes" ],
    300 => [ "Every 5 min", "5 minutes" ],
    600 => [ "Every 10 min", "10 minutes" ],
    900 => [ "Every 15 min", "15 minutes" ],
    1800 => [ "Every 30 min", "30 minutes" ],
    3600 => [ "Every hour", "1 hour" ]
  }.each do |seconds, (label, duration)|
    it "labels #{seconds}" do
      expect(described_class.call(seconds)).to eq(label)
      expect(described_class.duration(seconds)).to eq(duration)
    end
  end

  it "covers every interval" do
    expect(Check::INTERVALS).to all(satisfy { |seconds| described_class.call(seconds).start_with?("Every") })
  end

  it "labels every timeout" do
    expect(Check::TIMEOUTS.map { |seconds| described_class.duration(seconds) })
      .to eq([ "5 seconds", "10 seconds", "15 seconds", "30 seconds", "45 seconds", "1 minute" ])
  end
end
