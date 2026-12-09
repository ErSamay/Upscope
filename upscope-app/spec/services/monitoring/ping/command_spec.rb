require "rails_helper"

RSpec.describe Monitoring::Ping::Command do
  let(:v4) { IPAddr.new("93.184.215.14") }
  let(:v6) { IPAddr.new("2606:2800:220:1:248:1893:25c8:1946") }

  it "builds Linux arrays" do
    expect(described_class.new(v4, timeout: 5, darwin: false).argv).to eq(%w[ping -n -c 1 -W 5 93.184.215.14])
    expect(described_class.new(v6, timeout: 5, darwin: false).argv).to eq(%w[ping -6 -n -c 1 -W 5 2606:2800:220:1:248:1893:25c8:1946])
  end

  it "builds macOS arrays, with the timeout in milliseconds" do
    expect(described_class.new(v4, timeout: 5, darwin: true).argv).to eq(%w[ping -n -c 1 -W 5000 93.184.215.14])
    expect(described_class.new(v6, timeout: 5, darwin: true).argv).to eq(%w[ping6 -n -c 1 2606:2800:220:1:248:1893:25c8:1946])
  end

  it "detects the platform by default" do
    expect(described_class.new(v4, timeout: 5).argv).to include("ping")
  end
end
