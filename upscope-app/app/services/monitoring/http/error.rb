module Monitoring
  module Http
    # Every error Monitoring::Http::Client raises. Each has the error code a checker reports
    # (Monitoring::ErrorCodes).
    class Error < StandardError
      def self.code = self::CODE

      def code = self.class.code

      class Timeout < Error; CODE = "timeout"; end
      class ConnectionRefused < Error; CODE = "connection_refused"; end
      class ConnectionReset < Error; CODE = "connection_reset"; end
      class DnsFailure < Error; CODE = "dns_failure"; end
      class SslError < Error; CODE = "ssl_error"; end
      class TooManyRedirects < Error; CODE = "too_many_redirects"; end
      class BlockedTarget < Error; CODE = "blocked_target"; end
      class InvalidUrl < Error; CODE = "invalid_url"; end
    end
  end
end
