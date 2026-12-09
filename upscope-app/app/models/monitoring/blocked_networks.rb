require "ipaddr"

module Monitoring
  # IP ranges Upscope never checks: private, loopback, link-local, reserved and documentation ranges.
  # Used by UrlValidator at save time (spec 004) and Monitoring::TargetGuard at run time (spec 005).
  module BlockedNetworks
    RANGES = %w[
      0.0.0.0/8 10.0.0.0/8 100.64.0.0/10 127.0.0.0/8 169.254.0.0/16 172.16.0.0/12
      192.0.0.0/24 192.0.2.0/24 192.168.0.0/16 198.18.0.0/15 198.51.100.0/24 203.0.113.0/24
      224.0.0.0/4 240.0.0.0/4 255.255.255.255/32
      ::/128 ::1/128 64:ff9b::/96 fc00::/7 fe80::/10 ff00::/8
    ].map { |range| IPAddr.new(range) }.freeze
    LOCAL_SUFFIXES = %w[.localhost .local .internal].freeze

    module_function

    # ip is an IPAddr or an IP string. IPv4-mapped IPv6 (::ffff:a.b.c.d) is checked as the IPv4 address.
    # Raises IPAddr::InvalidAddressError for a string that is not an IP.
    def blocked?(ip)
      address = ip.is_a?(IPAddr) ? ip : IPAddr.new(ip.to_s)
      address = address.native if address.ipv4_mapped?
      RANGES.any? { |range| range.family == address.family && range.include?(address) }
    end

    # Names that only mean something on a local network. Used by UrlValidator and HostValidator (spec 012).
    def local_name?(host)
      host = host.to_s.downcase.chomp(".")
      host == "localhost" || LOCAL_SUFFIXES.any? { |suffix| host.end_with?(suffix) }
    end
  end
end
