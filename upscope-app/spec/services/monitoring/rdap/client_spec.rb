require "rails_helper"

RSpec.describe Monitoring::Rdap::Client do
  let(:bootstrap) { instance_double(Monitoring::Rdap::Bootstrap) }
  let(:client) { described_class.new(bootstrap: bootstrap) }
  let(:url) { "https://rdap.verisign.com/com/v1/domain/example.com" }

  before do
    allow(bootstrap).to receive(:base_url_for) { |tld| "https://rdap.verisign.com/com/v1/" if tld == "com" }
  end

  it "reads the expiration event from a real .com reply" do
    stub_request(:get, url).with(headers: { "Accept" => "application/rdap+json" })
                           .to_return(status: 200, body: Rails.root.join("spec/fixtures/rdap/example_com.json").read)

    expect(client.expiration_for("www.example.com")).to eq(Time.utc(2027, 8, 13, 4))
  end

  it "raises NotFound on 404" do
    stub_request(:get, url).to_return(status: 404)

    expect { client.expiration_for("example.com") }.to raise_error(Monitoring::Rdap::NotFound)
  end

  it "raises Unsupported for a TLD without RDAP, without a request" do
    expect { client.expiration_for("example.io") }.to raise_error(Monitoring::Rdap::Unsupported)
  end

  it "raises LookupError without an expiration event, on bad JSON and on timeout" do
    stub_request(:get, url).to_return({ status: 200, body: { events: [ { eventAction: "registration", eventDate: "1995-08-14T04:00:00Z" } ] }.to_json },
                                      { status: 200, body: "not json" })

    expect { client.expiration_for("example.com") }.to raise_error(Monitoring::Rdap::LookupError, /No expiration/)
    expect { client.expiration_for("example.com") }.to raise_error(Monitoring::Rdap::LookupError, /Invalid RDAP/)

    stub_request(:get, url).to_timeout
    expect { client.expiration_for("example.com") }.to raise_error(Monitoring::Rdap::LookupError)
  end

  it "follows an HTTPS redirect" do
    stub_request(:get, url).to_return(status: 302, headers: { "Location" => "https://rdap.example.net/domain/example.com" })
    stub_request(:get, "https://rdap.example.net/domain/example.com").to_return(status: 200, body: Rails.root.join("spec/fixtures/rdap/example_com.json").read)

    expect(client.expiration_for("example.com")).to eq(Time.utc(2027, 8, 13, 4))
  end
end
