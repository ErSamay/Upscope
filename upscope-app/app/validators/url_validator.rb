require "ipaddr"

# URL rules for HTTP checks (spec 004). Usage: validates :target, url: true
# Host names are not resolved here. Monitoring::TargetGuard checks DNS at run time (spec 005).
class UrlValidator < ActiveModel::EachValidator
  SCHEMES = %w[http https].freeze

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
    return true if Monitoring::BlockedNetworks.local_name?(host)

    Monitoring::BlockedNetworks.blocked?(IPAddr.new(host.downcase.chomp(".")))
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
