require "net/http"

module Monitoring
  module Rdap
    # A small HTTPS GET for RDAP (spec 015). Hosts come from the IANA bootstrap file, never from users,
    # so the SSRF guard is not needed. Follows up to 3 HTTPS redirects. Raises LookupError on network errors.
    module Fetcher
      TIMEOUT = 10
      MAX_REDIRECTS = 3
      MAX_BODY = 2_000_000
      NETWORK_ERRORS = [ Net::OpenTimeout, Net::ReadTimeout, SocketError, SystemCallError, OpenSSL::SSL::SSLError, EOFError ].freeze

      module_function

      # Returns [status, body].
      def get(url, accept:)
        uri = URI.parse(url)
        (MAX_REDIRECTS + 1).times do
          raise LookupError, "Only HTTPS: #{uri}" unless uri.is_a?(URI::HTTPS)

          response = request(uri, accept)
          return [ response.code.to_i, response.body.to_s.byteslice(0, MAX_BODY) ] unless response.is_a?(Net::HTTPRedirection)

          uri = URI.join(uri.to_s, response["location"].to_s)
        end
        raise LookupError, "Too many redirects"
      rescue *NETWORK_ERRORS => error
        raise LookupError, "#{error.class}: #{error.message}"
      rescue URI::Error => error
        raise LookupError, "Invalid URL: #{error.message}"
      end

      def request(uri, accept)
        Net::HTTP.start(uri.hostname, uri.port, nil, use_ssl: true, open_timeout: TIMEOUT, read_timeout: TIMEOUT,
                                                     ssl_timeout: TIMEOUT) do |http|
          http.request(Net::HTTP::Get.new(uri, "Accept" => accept, "User-Agent" => "UpscopeBot/1.0"))
        end
      end
    end
  end
end
