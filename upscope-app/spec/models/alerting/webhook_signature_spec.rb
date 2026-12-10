require "rails_helper"

RSpec.describe Alerting::WebhookSignature do
  # Computed outside Ruby (Python hmac), so the test does not trust our own code.
  let(:expected) { "v1=cdf00496958d4daba5280fc7133e79bfde2b5a0c136d39dfdc214092eadfa9c6" }

  it "matches a known vector" do
    expect(described_class.header("whsec_test", 1_765_102_530, '{"a":1}')).to eq(expected)
  end

  it "detects tampering" do
    expect(described_class.valid?("whsec_test", 1_765_102_530, '{"a":1}', expected)).to be true
    expect(described_class.valid?("whsec_test", 1_765_102_530, '{"a":2}', expected)).to be false
    expect(described_class.valid?("whsec_test", 1_765_102_531, '{"a":1}', expected)).to be false
    expect(described_class.valid?("whsec_other", 1_765_102_530, '{"a":1}', expected)).to be false
  end
end
