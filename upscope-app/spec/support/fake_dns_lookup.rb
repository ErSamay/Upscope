# Stand-in for StatusPages::DnsLookup (spec 022). FakeDnsLookup.new(cnames: { host => target }, addresses: { host => [ip] }).
class FakeDnsLookup
  def initialize(cnames: {}, addresses: {})
    @cnames = cnames
    @addresses = addresses
  end

  def cname(host) = @cnames[host]

  def addresses(host) = Array(@addresses[host]).sort
end
