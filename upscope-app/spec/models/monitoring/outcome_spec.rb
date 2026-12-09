require "rails_helper"

RSpec.describe Monitoring::Outcome do
  it "builds a pass with defaults" do
    outcome = described_class.pass(response_time_ms: 120, status_code: 200)

    expect(outcome).to have_attributes(passed: true, response_time_ms: 120, status_code: 200,
                                       error_code: nil, error_message: nil, details: {})
    expect(outcome).to be_passed
  end

  it "builds a fail with defaults" do
    outcome = described_class.fail(error_code: "timeout", error_message: "Timed out")

    expect(outcome).to have_attributes(passed: false, response_time_ms: nil, status_code: nil,
                                       error_code: "timeout", error_message: "Timed out", details: {})
    expect(outcome).not_to be_passed
  end

  it "is immutable" do
    expect { described_class.pass.instance_variable_set(:@passed, false) }.to raise_error(FrozenError)
  end
end
