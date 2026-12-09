require "rails_helper"

RSpec.describe HostValidator do
  def error(value) = described_class.error_for(value)

  it "accepts host names and public IPs" do
    %w[example.com sub.example.co.uk xn--bcher-kva.example a-b.example.com example.com. 93.184.215.14
       2606:2800:220:1:248:1893:25c8:1946].each do |host|
      expect(error(host)).to be_nil, host
    end
    expect(error("  example.com  ")).to be_nil
  end

  {
    "https://example.com" => :host_invalid, "example.com/path" => :host_invalid, "user@example.com" => :host_invalid,
    "exa mple.com" => :host_invalid, "localhost" => :host_invalid, "-bad.example.com" => :host_invalid,
    "bad-.example.com" => :host_invalid, "ex_ample.com" => :host_invalid, "#{'a' * 64}.com" => :host_invalid,
    "example.com:8080" => :host_port, "printer.local" => :url_private, "db.internal" => :url_private,
    "10.0.0.5" => :url_private, "127.0.0.1" => :url_private, "::1" => :url_private, "203.0.113.1" => :url_private
  }.each do |host, expected|
    it "rejects #{host.inspect} with #{expected}" do
      expect(error(host)).to eq(expected)
    end
  end

  it "rejects names over 253 characters" do
    long_name = "#{Array.new(5, 'a' * 60).join('.')}.com"

    expect(error(long_name)).to eq(:host_invalid)
  end

  it "allows private and local targets with ALLOW_PRIVATE_TARGETS=true" do
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("ALLOW_PRIVATE_TARGETS").and_return("true")

    expect(error("10.0.0.5")).to be_nil
    expect(error("printer.local")).to be_nil
    expect(error("example.com:8080")).to eq(:host_port)
  end

  it "shows readable messages on a check" do
    check = Check.new(kind: "ping", target: "https://example.com", account: Account.new)
    check.validate

    expect(check.errors[:target]).to eq([ "must be a host name or IP, without http://" ])
  end
end
