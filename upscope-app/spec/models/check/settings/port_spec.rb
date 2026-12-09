require "rails_helper"

RSpec.describe Check::Settings::Port, type: :model do
  it "sets the port from a preset, ignoring a submitted port" do
    settings = described_class.new(preset: "ssh", port: "23")

    expect(settings).to be_valid
    expect(settings.port).to eq(22)
    expect(settings.to_h).to eq("preset" => "ssh", "port" => 22)
  end

  it "has the documented presets" do
    expect(described_class::PRESETS).to include("http" => 80, "https" => 443, "postgresql" => 5432, "redis" => 6379)
    expect(described_class::PRESETS.size).to eq(13)
  end

  it "uses the submitted port for custom, within 1 to 65535" do
    expect(described_class.new(preset: "custom", port: "8443")).to be_valid
    expect(described_class.new(preset: "custom", port: "8443").to_h).to eq("preset" => "custom", "port" => 8443)
    [ nil, "0", "70000", "abc", "-1" ].each do |port|
      expect(described_class.new(preset: "custom", port: port)).not_to be_valid, port.inspect
    end
  end

  it "defaults to custom and rejects an unknown preset" do
    expect(described_class.new.preset).to eq("custom")
    expect(described_class.new(preset: "telnet", port: "23")).not_to be_valid
  end
end
