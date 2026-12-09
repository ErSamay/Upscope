require "ipaddr"

# URL rules for HTTP checks (spec 004). Usage: validates :target, url: true
# Host names are not resolved here. Monitoring::TargetGuard checks DNS at run time (spec 005).
class UrlValidator < ActiveModel::EachValidator
  SCHEMES = %w[http https].freeze
  PRIVATE_SUFFIXES = %w[.localhost .local .internal].freeze

  def self.error_for(value)
    uri = URI.parse(value.to_s)
    return :url_scheme unless SCHEMES.include?(uri.scheme&.downcase)
    return :url_invalid if uri.hostname.blank?
    return :url_credentials if uri.userinfo
    return :url_private if private_host?(uri.hostname) && !allow_private_targets?

    nil
  rescue URI::InvalidURIError
    :url_invalid
  end

  def self.private_host?(host)
    host = host.downcase.chomp(".")
    return true if host == "localhost" || PRIVATE_SUFFIXES.any? { |suffix| host.end_with?(suffix) }

    Monitoring::BlockedNetworks.blocked?(IPAddr.new(host))
  rescue IPAddr::InvalidAddressError
    false # A host name, not an IP literal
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
