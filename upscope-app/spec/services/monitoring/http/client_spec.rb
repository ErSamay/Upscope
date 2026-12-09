require "rails_helper"

RSpec.describe Monitoring::Http::Client do
  let(:client) { described_class.new("https://example.com/", timeout: 5) }

  before do
    stub_dns("example.com" => "93.184.215.14", "www.example.com" => "93.184.215.15", "evil.example.com" => "10.0.0.5")
  end

  it "returns the response of a 200" do
    stub_request(:get, "https://example.com/").to_return(status: 200, body: "ok")

    response = client.call

    expect(response).to have_attributes(status: 200, body: "ok", final_url: "https://example.com/",
                                        redirects: [], resolved_ip: "93.184.215.14")
    expect(response.elapsed_ms).to be >= 0
  end

  it "sends the bot headers" do
    stub = stub_request(:get, "https://example.com/")
           .with(headers: { "User-Agent" => "UpscopeBot/1.0", "Accept" => "*/*", "Accept-Encoding" => "identity" })
    client.call

    expect(stub).to have_been_requested
  end

  it "returns a 500 as a response, not an error" do
    stub_request(:get, "https://example.com/").to_return(status: 500)

    expect(client.call.status).to eq(500)
  end

  it "follows a redirect chain" do
    stub_request(:get, "https://example.com/").to_return(status: 301, headers: { "Location" => "/a" })
    stub_request(:get, "https://example.com/a").to_return(status: 302, headers: { "Location" => "https://www.example.com/b" })
    stub_request(:get, "https://www.example.com/b").to_return(status: 200)

    response = client.call

    expect(response.redirects).to eq([ "https://example.com/a", "https://www.example.com/b" ])
    expect(response.final_url).to eq("https://www.example.com/b")
    expect(response.resolved_ip).to eq("93.184.215.15")
  end

  it "refuses a redirect to a blocked IP" do
    stub_request(:get, "https://example.com/").to_return(status: 302, headers: { "Location" => "http://169.254.169.254/latest" })

    expect { client.call }.to raise_error(Monitoring::Http::Error::BlockedTarget)
    expect(a_request(:get, "http://169.254.169.254/latest")).not_to have_been_made
  end

  it "refuses a redirect to a host that resolves to a private IP" do
    stub_request(:get, "https://example.com/").to_return(status: 302, headers: { "Location" => "https://evil.example.com/" })

    expect { client.call }.to raise_error(Monitoring::Http::Error::BlockedTarget)
  end

  it "stops after 5 redirects" do
    stub_request(:get, "https://example.com/").to_return(status: 302, headers: { "Location" => "/" })

    expect { client.call }.to raise_error(Monitoring::Http::Error::TooManyRedirects)
    expect(a_request(:get, "https://example.com/")).to have_been_made.times(6)
  end

  it "maps a timeout" do
    stub_request(:get, "https://example.com/").to_timeout

    expect { client.call }.to raise_error(Monitoring::Http::Error::Timeout)
  end

  it "maps a refused connection" do
    stub_request(:get, "https://example.com/").to_raise(Errno::ECONNREFUSED)

    expect { client.call }.to raise_error(Monitoring::Http::Error::ConnectionRefused)
  end

  it "maps an unreachable host to refused with the original message" do
    stub_request(:get, "https://example.com/").to_raise(Errno::EHOSTUNREACH)

    expect { client.call }.to raise_error(Monitoring::Http::Error::ConnectionRefused, /no route to host/i)
  end

  it "maps a reset connection" do
    stub_request(:get, "https://example.com/").to_raise(EOFError)

    expect { client.call }.to raise_error(Monitoring::Http::Error::ConnectionReset)
  end

  it "maps an SSL error with the OpenSSL message" do
    stub_request(:get, "https://example.com/").to_raise(OpenSSL::SSL::SSLError.new("certificate verify failed"))

    expect { client.call }.to raise_error(Monitoring::Http::Error::SslError, /certificate verify failed/)
  end

  it "caps the body at max_body_bytes" do
    stub_request(:get, "https://example.com/").to_return(status: 200, body: "a" * 2_000_000)

    expect(client.call.body.bytesize).to eq(1_048_576)
  end

  it "connects to the checked IP" do
    stub_request(:get, "https://example.com/")
    expect_any_instance_of(Net::HTTP).to receive(:ipaddr=).with("93.184.215.14").and_call_original

    client.call
  end

  it "rejects a non-http URL" do
    expect { described_class.new("ftp://example.com", timeout: 5).call }.to raise_error(Monitoring::Http::Error::InvalidUrl)
  end
end
