require "net/http"

module Monitoring
  module Http
    # One GET with the SSRF guard on every hop, IP pinning, redirects, timeouts and a capped body read.
    # Raises only Monitoring::Http::Error subclasses. Monitoring::Checkers::HttpChecker turns them into outcomes.
    class Client
      REDIRECT_CODES = [ 301, 302, 303, 307, 308 ].freeze
      HEADERS = { "User-Agent" => "UpscopeBot/1.0", "Accept" => "*/*", "Accept-Encoding" => "identity" }.freeze
      ERRORS = {
        Net::OpenTimeout => Error::Timeout, Net::ReadTimeout => Error::Timeout, Net::WriteTimeout => Error::Timeout,
        Errno::ETIMEDOUT => Error::Timeout, Errno::ECONNREFUSED => Error::ConnectionRefused,
        Errno::EHOSTUNREACH => Error::ConnectionRefused, Errno::ENETUNREACH => Error::ConnectionRefused,
        Errno::ECONNRESET => Error::ConnectionReset, EOFError => Error::ConnectionReset,
        OpenSSL::SSL::SSLError => Error::SslError
      }.freeze

      def initialize(url, timeout:, max_redirects: 5, max_body_bytes: 1_048_576)
        @url = url
        @timeout = timeout
        @max_redirects = max_redirects
        @max_body_bytes = max_body_bytes
      end

      def call
        @started_at = monotonic_now
        uri = parse(@url)
        redirects = []

        loop do
          ip = TargetGuard.new(uri.hostname).resolve!
          response, body = fetch(uri, ip)
          return build_response(response, body, uri, redirects, ip) unless redirect?(response)

          uri = follow(uri, response, redirects)
        end
      end

      private

      def follow(uri, response, redirects)
        raise Error::TooManyRedirects, "More than #{@max_redirects} redirects" if redirects.size >= @max_redirects
        raise Error::Timeout, "Timed out after #{@timeout} seconds" if elapsed_ms > @timeout * 1000

        next_uri = parse(URI.join(uri.to_s, response["location"]).to_s)
        redirects << next_uri.to_s
        next_uri
      rescue URI::Error
        raise Error::InvalidUrl, "Invalid redirect location: #{response['location']}"
      end

      def fetch(uri, ip)
        http = connection(uri, ip)
        http.start do |conn|
          conn.request(Net::HTTP::Get.new(uri, HEADERS)) do |response|
            # Returning from inside the block skips the rest of the body; start closes the socket.
            return [ response, read_capped(response) ]
          end
        end
      rescue *ERRORS.keys => error
        raise ERRORS.fetch(ERRORS.keys.find { |klass| error.is_a?(klass) }), error.message
      end

      def connection(uri, ip)
        # nil proxy: never pick up http_proxy from ENV, which would bypass the IP pinning below
        http = Net::HTTP.new(uri.hostname, uri.port, nil)
        http.ipaddr = ip.to_s # connect to the checked IP. SNI and Host still use the host name
        http.use_ssl = uri.scheme == "https"
        http.verify_mode = OpenSSL::SSL::VERIFY_PEER if http.use_ssl?
        http.open_timeout = http.read_timeout = http.write_timeout = http.ssl_timeout = @timeout
        http
      end

      def read_capped(response)
        body = +""
        response.read_body do |chunk|
          body << chunk.byteslice(0, @max_body_bytes - body.bytesize)
          break if body.bytesize >= @max_body_bytes
        end
        body
      end

      def redirect?(response)
        REDIRECT_CODES.include?(response.code.to_i) && response["location"].present?
      end

      def build_response(response, body, uri, redirects, ip)
        Response.new(status: response.code.to_i, headers: response.to_hash, body: body, final_url: uri.to_s,
                     redirects: redirects, resolved_ip: ip.to_s, elapsed_ms: elapsed_ms)
      end

      def parse(url)
        uri = URI.parse(url.to_s)
        raise Error::InvalidUrl, "Only http and https URLs: #{url}" unless uri.is_a?(URI::HTTP) && uri.hostname.present?

        uri
      rescue URI::InvalidURIError
        raise Error::InvalidUrl, "Invalid URL: #{url}"
      end

      def elapsed_ms
        ((monotonic_now - @started_at) * 1000).round
      end

      def monotonic_now
        Process.clock_gettime(Process::CLOCK_MONOTONIC)
      end
    end
  end
end
