require "rails_helper"

RSpec.describe Monitoring::DomainName do
  {
    "example.com" => "example.com", "www.shop.example.co.uk" => "example.co.uk", "API.Example.COM." => "example.com",
    "foo.github.io" => "github.io", "sub.example.in" => "example.in",
    "93.184.215.14" => nil, "2606:2800:220:1:248:1893:25c8:1946" => nil, "[::1]" => nil,
    "localhost" => nil, "com" => nil, "" => nil, nil => nil, "not a host" => nil
  }.each do |host, expected|
    it "gives #{expected.inspect} for #{host.inspect}" do
      expect(described_class.registrable(host)).to eq(expected)
    end
  end
end
