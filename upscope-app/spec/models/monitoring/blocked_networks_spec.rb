require "rails_helper"

RSpec.describe Monitoring::BlockedNetworks do
  {
    "0.0.0.0/8" => "0.1.2.3", "10.0.0.0/8" => "10.20.30.40", "100.64.0.0/10" => "100.64.1.1",
    "127.0.0.0/8" => "127.0.0.1", "169.254.0.0/16" => "169.254.169.254", "172.16.0.0/12" => "172.31.255.1",
    "192.0.0.0/24" => "192.0.0.8", "192.0.2.0/24" => "192.0.2.10", "192.168.0.0/16" => "192.168.1.1",
    "198.18.0.0/15" => "198.19.0.1", "198.51.100.0/24" => "198.51.100.7", "203.0.113.0/24" => "203.0.113.9",
    "224.0.0.0/4" => "239.1.1.1", "240.0.0.0/4" => "250.1.1.1", "255.255.255.255/32" => "255.255.255.255",
    "::/128" => "::", "::1/128" => "::1", "64:ff9b::/96" => "64:ff9b::808:808",
    "fc00::/7" => "fd12:3456::1", "fe80::/10" => "fe80::1", "ff00::/8" => "ff02::1"
  }.each do |range, ip|
    it "blocks #{ip} in #{range}" do
      expect(described_class.blocked?(ip)).to be(true)
    end
  end

  %w[8.8.8.8 1.1.1.1 93.184.215.14 2606:4700:4700::1111].each do |ip|
    it "allows public #{ip}" do
      expect(described_class.blocked?(ip)).to be(false)
    end
  end

  it "checks the IPv4 address inside an IPv4-mapped IPv6 address" do
    expect(described_class.blocked?("::ffff:127.0.0.1")).to be(true)
    expect(described_class.blocked?("::ffff:10.0.0.1")).to be(true)
    expect(described_class.blocked?("::ffff:8.8.8.8")).to be(false)
  end

  it "accepts an IPAddr" do
    expect(described_class.blocked?(IPAddr.new("192.168.0.5"))).to be(true)
  end

  it "raises for something that is not an IP" do
    expect { described_class.blocked?("example.com") }.to raise_error(IPAddr::InvalidAddressError)
  end
end
