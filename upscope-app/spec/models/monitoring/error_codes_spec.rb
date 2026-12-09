require "rails_helper"

RSpec.describe Monitoring::ErrorCodes do
  it "has a label for every code" do
    labels = described_class::ALL.map { |code| described_class.label(code, status_code: 503) }

    expect(labels).to include("Timeout", "DNS lookup failed", "Address not allowed", "HTTP 503")
    expect(labels).to all(be_present)
    expect(labels.grep(/translation missing/i)).to be_empty
  end

  it "matches every client error code" do
    client_codes = Monitoring::Http::Error.constants.map { |name| Monitoring::Http::Error.const_get(name) }
                                          .select { |klass| klass.is_a?(Class) }.map(&:code)

    expect(described_class::ALL).to include(*client_codes)
  end

  it "raises for an unknown code" do
    expect { described_class.label("nope") }.to raise_error(ArgumentError)
  end
end
