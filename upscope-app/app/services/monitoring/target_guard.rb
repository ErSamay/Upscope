require "ipaddr"
require "resolv"

module Monitoring
  # Resolves a host once and refuses blocked addresses (SSRF, spec 000 section 11).
  # The client then connects to exactly the returned IP.
  class TargetGuard
    DNS_TIMEOUT = 3

    def initialize(host)
      @host = host.to_s.delete_prefix("[").delete_suffix("]")
    end

    # Returns one IPAddr: the first IPv4 address, or the first IPv6 address if there is no IPv4.
    def resolve!
      addresses = literal_ip ? [ literal_ip ] : lookup
      raise Http::Error::DnsFailure, "No address found for #{@host}" if addresses.empty?

      refuse_blocked!(addresses) unless allow_private_targets?
      addresses.find(&:ipv4?) || addresses.first
    end

    private

    def refuse_blocked!(addresses)
      blocked = addresses.find { |address| BlockedNetworks.blocked?(address) }
      raise Http::Error::BlockedTarget, "#{@host} resolves to a blocked address (#{blocked})" if blocked
    end

    def literal_ip
      return @literal_ip if defined?(@literal_ip)

      @literal_ip = begin
        IPAddr.new(@host)
      rescue IPAddr::InvalidAddressError
        nil
      end
    end

    def lookup
      raw = allow_private_targets? ? system_lookup : dns_lookup
      raw.map { |address| IPAddr.new(address.to_s) }.uniq
    end

    # Resolv::DNS does not read /etc/hosts, which is what we want in production.
    def dns_lookup
      Resolv::DNS.open do |dns|
        dns.timeouts = DNS_TIMEOUT
        dns.getaddresses(@host)
      end
    end

    # Development only (ALLOW_PRIVATE_TARGETS=true), so "localhost" resolves.
    def system_lookup
      Addrinfo.getaddrinfo(@host, nil, nil, :STREAM).map(&:ip_address)
    rescue SocketError
      []
    end

    def allow_private_targets?
      ENV["ALLOW_PRIVATE_TARGETS"] == "true"
    end
  end
end
