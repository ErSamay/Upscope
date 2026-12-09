require "rails_helper"

RSpec.describe Monitoring::Rdap::Bootstrap do
  let(:cache) { ActiveSupport::Cache::MemoryStore.new }

  before do
    allow(Rails).to receive(:cache).and_return(cache)
    stub_request(:get, described_class::URL).to_return(status: 200, body: Rails.root.join("spec/fixtures/rdap/dns.json").read)
  end

  it "picks the base URL for a TLD, with a trailing slash" do
    bootstrap = described_class.new

    expect(bootstrap.base_url_for("com")).to eq("https://rdap.verisign.com/com/v1/")
    expect(bootstrap.base_url_for("UK")).to eq("https://rdap.nominet.uk/uk/")
  end

  it "is nil for a TLD without RDAP" do
    expect(described_class.new.base_url_for("io")).to be_nil
  end

  it "downloads once and caches for 24 hours" do
    described_class.new.base_url_for("com")
    described_class.new.base_url_for("org")

    expect(a_request(:get, described_class::URL)).to have_been_made.once
  end

  it "raises LookupError when IANA fails" do
    stub_request(:get, described_class::URL).to_return(status: 503)

    expect { described_class.new.base_url_for("com") }.to raise_error(Monitoring::Rdap::LookupError)
  end
end
