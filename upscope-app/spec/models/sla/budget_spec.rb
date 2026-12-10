require "rails_helper"

RSpec.describe Sla::Budget do
  it "is (1 - target) of the monitored time, and can go negative" do
    budget = described_class.new(target: 99.9, monitored_seconds: 30 * 86_400, used_seconds: 600)

    expect(budget.total_seconds).to eq(2592)
    expect(budget.remaining_seconds).to eq(1992)
    expect(budget.used_ratio).to be_within(0.001).of(600 / 2592.0)

    over = described_class.new(target: 99.9, monitored_seconds: 86_400, used_seconds: 600)
    expect(over.remaining_seconds).to eq(86 - 600)
    expect(over).to be_over
    expect(over.used_ratio).to eq(1.0)
  end

  it "has an empty bar without monitored time" do
    expect(described_class.new(target: 99.9, monitored_seconds: 0, used_seconds: 0).used_ratio).to eq(0.0)
  end
end
