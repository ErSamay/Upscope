require "rails_helper"

RSpec.describe Charts::Scale do
  {
    nil => 1, 0 => 1, 1 => 1, 1.5 => 2, 2 => 2, 2.1 => 2.5, 3 => 5, 7 => 10, 182 => 200, 201 => 250, 260 => 500,
    999 => 1000, 1200 => 2000, 0.03 => 0.05
  }.each do |value, nice|
    it "rounds #{value.inspect} up to #{nice}" do
      expect(described_class.nice_max(value)).to eq(nice)
    end
  end

  it "uses the largest value and ignores nil" do
    expect(described_class.new([ 95, nil, 182 ]).max).to eq(200)
  end

  it "has 4 ticks" do
    expect(described_class.new([ 182 ]).ticks).to eq([ 50, 100, 150, 200 ])
    expect(described_class.new([ 230 ]).ticks).to eq([ 62.5, 125, 187.5, 250 ])
  end

  it "maps values to pixels from the bottom" do
    scale = described_class.new([ 200 ])

    expect(scale.y(0, 200)).to eq(200.0)
    expect(scale.y(100, 200)).to eq(100.0)
    expect(scale.y(200, 200)).to eq(0.0)
  end

  it "maps times to pixels" do
    t = Time.utc(2026, 12, 9)

    expect(described_class.x(t + 6.hours, t...(t + 1.day), 800)).to eq(200.0)
    expect(described_class.x(t, t...t, 800)).to eq(0.0)
  end

  it "labels milliseconds and seconds" do
    scale = described_class.new([ 1 ])

    expect([ 0, 95, 250, 999.6, 1000, 1200, 2000, 62.5 ].map { |value| scale.label(value) })
      .to eq([ "0 ms", "95 ms", "250 ms", "1000 ms", "1 s", "1.2 s", "2 s", "63 ms" ])
  end
end
