require "rails_helper"
require "socket"

RSpec.describe Monitoring::Checkers::PortChecker do
  def port_check(host, port)
    build(:check, kind: "port", target: host, timeout_seconds: 5, settings: { preset: "custom", port: port })
  end

  def allow_private_targets
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("ALLOW_PRIVATE_TARGETS").and_return("true")
  end

  it "is the checker for port" do
    expect(Monitoring::Checkers.for("port")).to eq(described_class)
  end

  it "passes when the port accepts a connection" do
    allow_private_targets
    server = TCPServer.new("127.0.0.1", 0)

    outcome = described_class.new(port_check("127.0.0.1", server.addr[1])).call

    expect(outcome).to have_attributes(passed: true, details: { resolved_ip: "127.0.0.1", port: server.addr[1] })
    expect(outcome.response_time_ms).to be >= 0
  ensure
    server&.close
  end

  it "fails with connection_refused on a closed port" do
    allow_private_targets
    server = TCPServer.new("127.0.0.1", 0)
    closed_port = server.addr[1]
    server.close

    expect(described_class.new(port_check("127.0.0.1", closed_port)).call)
      .to have_attributes(passed: false, error_code: "connection_refused", details: { resolved_ip: "127.0.0.1", port: closed_port })
  end

  [ Errno::ETIMEDOUT, IO::TimeoutError ].each do |error|
    it "fails with timeout on #{error}" do
      stub_dns("db.example.com" => "93.184.215.14")
      allow(Socket).to receive(:tcp).with("93.184.215.14", 5432, connect_timeout: 5).and_raise(error)

      expect(described_class.new(port_check("db.example.com", 5432)).call).to have_attributes(passed: false, error_code: "timeout")
    end
  end

  it "maps an unreachable host to connection_refused with the message" do
    stub_dns("db.example.com" => "93.184.215.14")
    allow(Socket).to receive(:tcp).and_raise(Errno::EHOSTUNREACH)

    expect(described_class.new(port_check("db.example.com", 5432)).call)
      .to have_attributes(error_code: "connection_refused", error_message: "No route to host")
  end

  it "fails with dns_failure and blocked_target without connecting" do
    expect(Socket).not_to receive(:tcp)
    stub_dns("db.example.com" => [], "inside.example.com" => "10.0.0.5")

    expect(described_class.new(port_check("db.example.com", 5432)).call.error_code).to eq("dns_failure")
    expect(described_class.new(port_check("inside.example.com", 5432)).call.error_code).to eq("blocked_target")
  end
end
