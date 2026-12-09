# No real DNS in tests (spec 005). Every spec starts with an empty DNS: any lookup finds nothing.
# Use stub_dns("example.com" => "93.184.215.14") to answer lookups.
module DnsHelpers
  FakeDns = Struct.new(:table) do
    attr_writer :timeouts

    def getaddresses(host)
      Array(table.fetch(host, []))
    end
  end

  def stub_dns(table)
    fake = FakeDns.new(table.transform_values { |ips| Array(ips) })
    allow(Resolv::DNS).to receive(:open) { |&block| block.call(fake) }
  end
end

RSpec.configure do |config|
  config.include DnsHelpers
  config.before { stub_dns({}) }
end
