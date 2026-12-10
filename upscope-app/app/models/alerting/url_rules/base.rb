module Alerting
  module UrlRules
    # Where a provider's webhook URLs live (spec 017). https and no credentials are checked by AlertChannel first.
    # Subclasses set HOSTS (exact) or HOST_SUFFIXES, and PATH_PREFIX.
    class Base
      HOSTS = [].freeze
      HOST_SUFFIXES = [].freeze
      PATH_PREFIX = "/".freeze

      def self.valid?(uri)
        host = uri.host.to_s.downcase
        host_ok = self::HOSTS.include?(host) || self::HOST_SUFFIXES.any? { host.end_with?(it) }
        host_ok && uri.path.to_s.start_with?(self::PATH_PREFIX)
      end

      # The error key under activerecord.errors.models.alert_channel.attributes.secret.webhook_url.
      def self.error_key(_uri = nil) = :"#{name.demodulize.underscore}_url"
    end
  end
end
