require "rails_helper"

RSpec.describe StatusPages::DnsLookup do
  def resource(type, **attrs) = instance_double(type, **attrs)

  it "reads the CNAME and the sorted addresses, with 3 second timeouts" do
    dns = instance_double(Resolv::DNS)
    allow(Resolv::DNS).to receive(:open).and_yield(dns)
    expect(dns).to receive(:timeouts=).with(3).twice
    allow(dns).to receive(:getresources).with("status.acme.com", Resolv::DNS::Resource::IN::CNAME)
                                        .and_return([ resource(Resolv::DNS::Resource::IN::CNAME, name: Resolv::DNS::Name.create("Domains.Upscope.example.")) ])
    allow(dns).to receive(:getresources).with("x.example", Resolv::DNS::Resource::IN::A)
                                        .and_return([ resource(Resolv::DNS::Resource::IN::A, address: Resolv::IPv4.create("203.0.113.9")) ])
    allow(dns).to receive(:getresources).with("x.example", Resolv::DNS::Resource::IN::AAAA).and_return([])

    expect(described_class.new.cname("status.acme.com")).to eq("domains.upscope.example")
    expect(described_class.new.addresses("x.example")).to eq([ "203.0.113.9" ])
  end

  it "treats resolver errors as no answer" do
    allow(Resolv::DNS).to receive(:open).and_raise(Resolv::ResolvError)

    expect(described_class.new.cname("x.example")).to be_nil
    expect(described_class.new.addresses("x.example")).to eq([])
  end
end
