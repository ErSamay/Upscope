require "rails_helper"

RSpec.describe StatusPages::OverallStatus do
  it "covers every banner" do
    expect(described_class.call([])).to eq(:none)
    expect(described_class.call(%w[paused paused])).to eq(:none)
    expect(described_class.call(%w[up pending paused])).to eq(:operational)
    expect(described_class.call(%w[down down paused])).to eq(:major)
    expect(described_class.call(%w[down up])).to eq(:partial)
    expect(described_class.call(%w[verifying verifying])).to eq(:partial)
    # Spec 024.
    expect(described_class.call(%w[up maintenance])).to eq(:maintenance)
    expect(described_class.call(%w[down maintenance])).to eq(:partial)
  end
end
