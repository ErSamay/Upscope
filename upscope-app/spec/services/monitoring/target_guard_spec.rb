require "rails_helper"

RSpec.describe Monitoring::TargetGuard do
  around do |example|
    original = ENV.fetch("ALLOW_PRIVATE_TARGETS", nil)
    ENV["ALLOW_PRIVATE_TARGETS"] = "false"
    example.run
  ensure
    ENV["ALLOW_PRIVATE_TARGETS"] = original
  end

  it "uses a public IP literal without DNS" do
    expect(Resolv::DNS).not_to receive(:open)

    expect(described_class.new("8.8.8.8").resolve!).to eq(IPAddr.new("8.8.8.8"))
    expect(described_class.new("[2606:4700:4700::1111]").resolve!).to eq(IPAddr.new("2606:4700:4700::1111"))
  end

  it "refuses a private IP literal" do
    expect { described_class.new("10.0.0.5").resolve! }.to raise_error(Monitoring::Http::Error::BlockedTarget)
  end

  it "resolves a public host and prefers IPv4" do
    stub_dns("example.com" => [ "2606:2800:220:1::1", "93.184.215.14" ])

    expect(described_class.new("example.com").resolve!).to eq(IPAddr.new("93.184.215.14"))
  end

  it "uses IPv6 when there is no IPv4" do
    stub_dns("v6.example.com" => [ "2606:2800:220:1::1" ])

    expect(described_class.new("v6.example.com").resolve!.ipv6?).to be(true)
  end

  it "refuses a host that resolves to a private IP" do
    stub_dns("evil.example.com" => [ "10.0.0.5" ])

    expect { described_class.new("evil.example.com").resolve! }.to raise_error(Monitoring::Http::Error::BlockedTarget, /10\.0\.0\.5/)
  end

  it "refuses a host with one public and one private IP" do
    stub_dns("mixed.example.com" => [ "93.184.215.14", "169.254.169.254" ])

    expect { described_class.new("mixed.example.com").resolve! }.to raise_error(Monitoring::Http::Error::BlockedTarget)
  end

  it "fails when DNS finds nothing" do
    expect { described_class.new("nothing.example.com").resolve! }.to raise_error(Monitoring::Http::Error::DnsFailure)
  end

  it "allows private targets and uses the system resolver with ALLOW_PRIVATE_TARGETS" do
    ENV["ALLOW_PRIVATE_TARGETS"] = "true"
    allow(Addrinfo).to receive(:getaddrinfo).with("localhost", nil, nil, :STREAM)
                                            .and_return([ Addrinfo.tcp("127.0.0.1", 80) ])

    expect(described_class.new("localhost").resolve!).to eq(IPAddr.new("127.0.0.1"))
    expect(described_class.new("10.0.0.5").resolve!).to eq(IPAddr.new("10.0.0.5"))
  end
end
