require "rails_helper"

RSpec.describe Monitoring::Intervals do
  describe ".overlap" do
    it "returns the common part" do
      expect(described_class.overlap([ 0, 10 ], [ 5, 20 ])).to eq([ 5, 10 ])
      expect(described_class.overlap([ 5, 20 ], [ 0, 10 ])).to eq([ 5, 10 ])
      expect(described_class.overlap([ 0, 30 ], [ 10, 20 ])).to eq([ 10, 20 ])
    end

    it "returns nil for touching or separate intervals" do
      expect(described_class.overlap([ 0, 10 ], [ 10, 20 ])).to be_nil
      expect(described_class.overlap([ 0, 5 ], [ 10, 20 ])).to be_nil
    end

    it "works with times" do
      t = Time.utc(2026, 12, 9)

      expect(described_class.overlap([ t, t + 60 ], [ t + 30, t + 90 ])).to eq([ t + 30, t + 60 ])
    end
  end

  describe ".merge" do
    it "joins overlapping and touching intervals, sorted" do
      expect(described_class.merge([ [ 20, 30 ], [ 0, 10 ], [ 5, 12 ], [ 12, 15 ] ])).to eq([ [ 0, 15 ], [ 20, 30 ] ])
    end

    it "keeps an interval inside another once and drops empty ones" do
      expect(described_class.merge([ [ 0, 100 ], [ 10, 20 ], [ 50, 50 ] ])).to eq([ [ 0, 100 ] ])
    end

    it "does not change its input" do
      input = [ [ 0, 10 ], [ 5, 20 ] ]
      described_class.merge(input)

      expect(input).to eq([ [ 0, 10 ], [ 5, 20 ] ])
    end
  end

  describe ".total" do
    it "counts every second once" do
      expect(described_class.total([ [ 0, 10 ], [ 5, 20 ], [ 30, 40 ] ])).to eq(30)
      expect(described_class.total([])).to eq(0)
    end
  end
end
