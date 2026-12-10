require "resolv"

module StatusPages
  # The two DNS questions custom domain verification asks (spec 022). Three second timeouts.
  # Errors count as "no answer", so a broken resolver keeps a domain pending instead of failing the job.
  class DnsLookup
    TIMEOUT = 3

    # The CNAME target without the trailing dot, lowercase, or nil.
    def cname(host)
      with_dns(nil) do |dns|
        dns.getresources(host, Resolv::DNS::Resource::IN::CNAME).first&.name&.to_s&.downcase&.chomp(".")
      end
    end

    # A and AAAA addresses, sorted.
    def addresses(host)
      with_dns([]) do |dns|
        records = dns.getresources(host, Resolv::DNS::Resource::IN::A) + dns.getresources(host, Resolv::DNS::Resource::IN::AAAA)
        records.map { it.address.to_s.downcase }.uniq.sort
      end
    end

    private

    def with_dns(fallback)
      Resolv::DNS.open do |dns|
        dns.timeouts = TIMEOUT
        yield dns
      end
    rescue Resolv::ResolvError, SocketError, IOError, SystemCallError
      fallback
    end
  end
end
