require "rails_helper"

RSpec.describe Monitoring::Checkers::HeartbeatChecker do
  it "always fails with no_heartbeat and says what was expected" do
    check = build(:check, :heartbeat, interval_seconds: 300, settings: { grace_seconds: 600 })

    expect(Monitoring::Checkers.for("heartbeat")).to eq(described_class)
    expect(described_class.new(check).call).to have_attributes(
      passed: false, error_code: "no_heartbeat", error_message: "Expected every 5 minutes plus 10 minutes grace"
    )
    expect(Monitoring::ErrorCodes.label("no_heartbeat")).to eq("No heartbeat received")
  end
end
