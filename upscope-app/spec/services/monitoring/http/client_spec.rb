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

  describe "certificate (spec 015)" do
    it "captures the certificate of the first hop only" do
      first = build_certificate(common_name: "example.com", not_after: Time.utc(2027, 1, 30))
      second = build_certificate(common_name: "www.example.com", not_after: Time.utc(2030, 1, 1))
      allow_any_instance_of(Net::HTTP).to receive(:peer_cert).and_return(first, second)
      stub_request(:get, "https://example.com/").to_return(status: 301, headers: { "Location" => "https://www.example.com/" })
      stub_request(:get, "https://www.example.com/").to_return(status: 200)

      certificate = client.call.certificate

      expect(certificate).to have_attributes(host: "example.com", subject: "example.com", not_after: Time.utc(2027, 1, 30))
    end

    it "has no certificate for plain HTTP" do
      stub_request(:get, "http://example.com/").to_return(status: 200)

      expect(described_class.new("http://example.com/", timeout: 5).call.certificate).to be_nil
    end
  end
  describe "request options (spec 016)" do
    def client_for(**options) = described_class.new("https://example.com/", timeout: 5, **options)

    it "sends each method" do
      Monitoring::Http::Client::REQUESTS.each_key do |method|
        stub = stub_request(method.downcase.to_sym, "https://example.com/").to_return(status: 200)
        client_for(method: method).call
        expect(stub).to have_been_requested
      end
    end

    it "sends user headers, keeps ours only when absent, and always identity encoding" do
      stub = stub_request(:get, "https://example.com/")
             .with(headers: { "User-Agent" => "Custom/2", "Accept" => "*/*", "X-Token" => "abc", "Accept-Encoding" => "identity" })
      client_for(headers: [ [ "User-Agent", "Custom/2" ], [ "X-Token", "abc" ], [ "Accept-Encoding", "gzip" ] ]).call

      expect(stub).to have_been_requested
    end

    it "sends basic auth and a body for POST" do
      stub = stub_request(:post, "https://example.com/").with(basic_auth: %w[ops hunter2], body: '{"a":1}')
      client_for(method: "POST", body: '{"a":1}', basic_auth: %w[ops hunter2]).call

      expect(stub).to have_been_requested
    end

    it "sends no body for GET" do
      stub_request(:get, "https://example.com/")
      client_for(body: "ignored").call

      expect(a_request(:get, "https://example.com/").with { it.body.blank? }).to have_been_made
    end

    it "follows a 302 after POST as GET without a body" do
      stub_request(:post, "https://example.com/").to_return(status: 302, headers: { "Location" => "/done" })
      stub_request(:get, "https://example.com/done").to_return(status: 200)

      expect(client_for(method: "POST", body: "x").call.status).to eq(200)
      expect(a_request(:get, "https://example.com/done").with { it.body.blank? }).to have_been_made
    end

    it "keeps method and body on 307 and turns any method into GET on 303" do
      stub_request(:put, "https://example.com/").to_return(status: 307, headers: { "Location" => "/again" })
      stub_request(:put, "https://example.com/again").with(body: "x").to_return(status: 303, headers: { "Location" => "/done" })
      stub_request(:get, "https://example.com/done").to_return(status: 200)

      expect(client_for(method: "PUT", body: "x").call.status).to eq(200)
    end

    it "drops credentials on a redirect to another host, and keeps them on the same host" do
      stub_request(:get, "https://example.com/").to_return(status: 301, headers: { "Location" => "https://example.com/a" })
      stub_request(:get, "https://example.com/a").with(basic_auth: %w[ops pw])
                                                 .to_return(status: 302, headers: { "Location" => "https://www.example.com/" })
      stub_request(:get, "https://www.example.com/").to_return(status: 200)

      client_for(basic_auth: %w[ops pw], headers: [ [ "Authorization", "Bearer t" ] ]).call

      expect(a_request(:get, "https://www.example.com/").with { it.headers.keys.none? { |name| name.casecmp?("Authorization") } })
        .to have_been_made
    end

    it "returns the 3xx when not following redirects" do
      stub_request(:get, "https://example.com/").to_return(status: 301, headers: { "Location" => "https://www.example.com/" })

      expect(client_for(follow_redirects: false).call).to have_attributes(status: 301, redirects: [])
    end
  end
end
