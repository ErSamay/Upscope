require "rails_helper"

RSpec.describe Check::Settings::Http do
  it "has defaults and stores nothing for them" do
    settings = described_class.new

    expect(settings).to have_attributes(http_method: "GET", up_status_codes: "200-399", follow_redirects: true, slow_threshold_ms: nil)
    expect(settings.to_h).to eq({})
    expect(described_class.new(http_method: "post", up_status_codes: "200 -299,401").to_h)
      .to eq("http_method" => "POST", "up_status_codes" => "200-299, 401")
  end

  it "allows the listed methods only" do
    expect(described_class::METHODS.map { described_class.new(http_method: it).valid? }).to all(be true)
    expect(described_class.new(http_method: "TRACE")).not_to be_valid
  end

  it "shows the parser message for bad codes" do
    settings = described_class.new(up_status_codes: "abc")

    expect(settings).not_to be_valid
    expect(settings.errors[:up_status_codes]).to eq([ "has an invalid part: abc. Use codes like 200 or ranges like 200-299" ])
  end

  it "keeps the slow threshold in range and below the timeout" do
    expect(described_class.new(slow_threshold_ms: 99)).not_to be_valid
    expect(described_class.new(slow_threshold_ms: 60_001)).not_to be_valid

    settings = described_class.new(slow_threshold_ms: 40_000)
    settings.timeout_seconds = 30
    expect(settings).not_to be_valid
    expect(settings.errors[:slow_threshold_ms]).to eq([ "must be below the timeout" ])

    settings.slow_threshold_ms = 2_000
    expect(settings).to be_valid
  end
end
