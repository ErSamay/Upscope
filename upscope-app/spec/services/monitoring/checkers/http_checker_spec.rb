require "rails_helper"

RSpec.describe Monitoring::Checkers::HttpChecker do
  let(:check) { build(:check, target: "https://example.com/", timeout_seconds: 10) }

  before { stub_dns("example.com" => "93.184.215.14") }

  it "is the checker for http" do
    expect(Monitoring::Checkers.for("http")).to eq(described_class)
    expect { Monitoring::Checkers.for("ftp") }.to raise_error(KeyError)
  end

  [ 200, 204, 301, 304, 399 ].each do |status|
    it "passes on #{status}" do
      response = Monitoring::Http::Response.new(status: status, headers: {}, body: "", final_url: "https://example.com/",
                                                redirects: [], resolved_ip: "93.184.215.14", elapsed_ms: 42)
      allow(Monitoring::Http::Client).to receive(:new).with("https://example.com/", timeout: 10, method: "GET", follow_redirects: true,
                                                                                         headers: [], body: nil, basic_auth: nil)
                                                     .and_return(instance_double(Monitoring::Http::Client, call: response))

      outcome = described_class.new(check).call

      expect(outcome).to have_attributes(passed: true, status_code: status, response_time_ms: 42)
      expect(outcome.details).to eq(resolved_ip: "93.184.215.14", redirects: [], final_url: "https://example.com/")
    end
  end

  [ 404, 500, 503 ].each do |status|
    it "fails with unexpected_status on #{status}" do
      stub_request(:get, "https://example.com/").to_return(status: status)

      outcome = described_class.new(check).call

      expect(outcome).to have_attributes(passed: false, error_code: "unexpected_status", status_code: status,
                                         error_message: "HTTP #{status}")
      expect(outcome.response_time_ms).not_to be_nil
    end
  end

  {
    Monitoring::Http::Error::Timeout => "timeout", Monitoring::Http::Error::ConnectionRefused => "connection_refused",
    Monitoring::Http::Error::ConnectionReset => "connection_reset", Monitoring::Http::Error::DnsFailure => "dns_failure",
    Monitoring::Http::Error::SslError => "ssl_error", Monitoring::Http::Error::TooManyRedirects => "too_many_redirects",
    Monitoring::Http::Error::BlockedTarget => "blocked_target", Monitoring::Http::Error::InvalidUrl => "invalid_url"
  }.each do |error, code|
    it "maps #{error.name.demodulize} to #{code}" do
      allow(Monitoring::Http::Client).to receive(:new).and_return(instance_double(Monitoring::Http::Client))
      allow(Monitoring::Http::Client.new("x", timeout: 1)).to receive(:call).and_raise(error, "boom")

      outcome = described_class.new(check).call

      expect(outcome).to have_attributes(passed: false, error_code: code, error_message: "boom", response_time_ms: nil)
    end
  end

  it "does not rescue bugs" do
    allow(Monitoring::Http::Client).to receive(:new).and_raise(NoMethodError)

    expect { described_class.new(check).call }.to raise_error(NoMethodError)
  end

  it "fails with blocked_target for a host that resolves to a private IP" do
    stub_dns("example.com" => "10.0.0.5")

    expect(described_class.new(check).call.error_code).to eq("blocked_target")
  end
  describe "status codes and slow responses (spec 016)" do
    it "uses the check's up status codes" do
      check.settings = { up_status_codes: "200-299, 401" }
      stub_request(:get, "https://example.com/").to_return({ status: 401 }, { status: 302, headers: { "Location" => "/x" } })

      expect(described_class.new(check).call.passed).to be true
      stub_request(:get, "https://example.com/").to_return(status: 302, headers: { "Location" => "https://example.com/x" })
      stub_request(:get, "https://example.com/x").to_return(status: 304)
      expect(described_class.new(check).call).to have_attributes(passed: false, error_code: "unexpected_status")
    end

    it "fails a response slower than the threshold" do
      check.settings = { slow_threshold_ms: 2_000 }
      response = Monitoring::Http::Response.new(status: 200, headers: {}, body: "", final_url: "https://example.com/",
                                                redirects: [], resolved_ip: "93.184.215.14", elapsed_ms: 2_400)
      allow(Monitoring::Http::Client).to receive(:new).and_return(instance_double(Monitoring::Http::Client, call: response))

      expect(described_class.new(check).call).to have_attributes(passed: false, error_code: "slow_response",
                                                                 error_message: "2.4 s, limit 2 s", response_time_ms: 2_400)
    end

    it "passes the method, headers, body and auth to the client" do
      check.settings = { http_method: "POST", follow_redirects: false }
      check.secret = { headers: [ { name: "X-Token", value: "abc" } ], body: "{}", auth_username: "ops", auth_password: "pw" }
      check.validate
      stub = stub_request(:post, "https://example.com/").with(headers: { "X-Token" => "abc" }, body: "{}", basic_auth: %w[ops pw])

      described_class.new(check).call

      expect(stub).to have_been_requested
    end
  end

  it "sends a plain GET when the plan lost custom HTTP requests (spec 031)" do
    check.settings = { http_method: "POST" }
    check.secret = { headers: [ { name: "X-Token", value: "abc" } ], body: "{}", auth_username: "ops", auth_password: "pw" }
    check.validate
    check.account.plan_key = "free"
    stub = stub_request(:get, "https://example.com/").with { |request| request.headers["X-Token"].nil? && request.body.blank? }

    described_class.new(check).call

    expect(stub).to have_been_requested
  end
end
