require "rails_helper"

RSpec.describe Incidents::DurationLabel do
  {
    0 => "0s", 45 => "45s", 60 => "1m", 61 => "1m 1s", 720 => "12m", 3600 => "1h", 3660 => "1h 1m",
    7980 => "2h 13m", 86_400 => "1d", 90_000 => "1d 1h", 273_600 => "3d 4h", 86_700 => "1d",
    3_466_800 => "40d 3h", 315_360_000 => "3650d", -5 => "0s", nil => "0s"
  }.each do |seconds, label|
    it "shows #{seconds.inspect} seconds as #{label}" do
      expect(described_class.call(seconds)).to eq(label)
    end
  end
end
