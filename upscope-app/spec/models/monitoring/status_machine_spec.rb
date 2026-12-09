require "rails_helper"

RSpec.describe Monitoring::StatusMachine do
  def step(status, failures, passed)
    described_class.next(status: status, consecutive_failures: failures, passed: passed)
  end

  it "has the spec constants" do
    expect(described_class::CONFIRMATIONS).to eq(2)
    expect(described_class::VERIFY_DELAY).to eq(20.seconds)
  end

  %w[pending up verifying down].each do |status|
    it "goes up on a pass from #{status}" do
      expect(step(status, 3, true)).to eq(status: "up", consecutive_failures: 0, verify: false)
    end
  end

  %w[pending up].each do |status|
    it "goes verifying on a fail from #{status}" do
      expect(step(status, 0, false)).to eq(status: "verifying", consecutive_failures: 1, verify: true)
    end
  end

  it "goes down when failures reach CONFIRMATIONS" do
    expect(step("verifying", 1, false)).to eq(status: "down", consecutive_failures: 2, verify: false)
  end

  it "stays down on more failures" do
    expect(step("down", 2, false)).to eq(status: "down", consecutive_failures: 3, verify: false)
  end

  %w[paused maintenance].each do |status|
    [ true, false ].each do |passed|
      it "leaves #{status} unchanged when passed is #{passed}" do
        expect(step(status, 4, passed)).to eq(status: status, consecutive_failures: 4, verify: false)
      end
    end
  end

  it "accepts symbols" do
    expect(step(:up, 0, false)[:status]).to eq("verifying")
  end
end
