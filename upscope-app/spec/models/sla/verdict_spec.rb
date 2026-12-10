require "rails_helper"

RSpec.describe Sla::Verdict do
  it "turns the lowest uptime into a verdict" do
    expect(described_class.call(lowest: nil, target: 99.9, warning: 99.95)).to eq("no_data")
    expect(described_class.call(lowest: 99.95, target: 99.9, warning: 99.95)).to eq("met")
    expect(described_class.call(lowest: 99.92, target: 99.9, warning: 99.95)).to eq("at_risk")
    expect(described_class.call(lowest: 99.9, target: 99.9, warning: 99.95)).to eq("at_risk")
    expect(described_class.call(lowest: 99.89, target: 99.9, warning: 99.95)).to eq("breached")
  end

  it "orders verdicts from best to worst" do
    expect(described_class.worse?("at_risk", "met")).to be(true)
    expect(described_class.worse?("breached", nil)).to be(true)
    expect(described_class.worse?("met", "at_risk")).to be(false)
    expect(described_class.worse?("at_risk", "at_risk")).to be(false)
  end
end
