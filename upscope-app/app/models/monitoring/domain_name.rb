require "ipaddr"

module Monitoring
  # The registrable domain of a host, for RDAP lookups (spec 015): www.shop.example.co.uk is example.co.uk.
  # Private suffixes (like github.io) are ignored, because registries only know the public ones.
  module DomainName
    module_function

    # nil for IP addresses and names that are not valid domains.
    def registrable(host)
      host = host.to_s.strip.downcase.chomp(".")
      return nil if host.empty? || ip?(host)

      PublicSuffix.domain(host, ignore_private: true)
    rescue PublicSuffix::Error
      nil
    end

    def ip?(host)
      IPAddr.new(host.delete_prefix("[").delete_suffix("]"))
      true
    rescue IPAddr::InvalidAddressError, IPAddr::AddressFamilyError
      false
    end
  end
end
