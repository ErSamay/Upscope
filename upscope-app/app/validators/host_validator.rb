require "ipaddr"

# Host rules for ping and port checks (spec 012). Usage: validates :target, host: true
# A host name or an IP literal: no scheme, path, user, space or port. Names are not resolved here.
class HostValidator < ActiveModel::EachValidator
  MAX_LENGTH = 253
  LABEL = /[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?/i
  HOST_NAME = /\A#{LABEL}(?:\.#{LABEL})+\.?\z/

  def self.error_for(value)
    host = value.to_s.strip
    return :host_invalid if host.length > MAX_LENGTH || host.match?(%r{[/@\s]|://})

    ip = ip_literal(host)
    return ip_error(ip) if ip
    return :host_port if host.include?(":")
    return :host_invalid unless host.match?(HOST_NAME)
    return :url_private if Monitoring::BlockedNetworks.local_name?(host) && !allow_private_targets?

    nil
  end

  def self.ip_literal(host)
    IPAddr.new(host)
  rescue IPAddr::InvalidAddressError, IPAddr::AddressFamilyError
    nil
  end

  def self.ip_error(ip)
    :url_private if Monitoring::BlockedNetworks.blocked?(ip) && !allow_private_targets?
  end

  def self.allow_private_targets?
    ENV["ALLOW_PRIVATE_TARGETS"] == "true"
  end

  def validate_each(record, attribute, value)
    return if value.blank? # presence is validated separately

    error = self.class.error_for(value)
    record.errors.add(attribute, error) if error
  end
end
