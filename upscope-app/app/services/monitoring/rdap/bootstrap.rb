module Monitoring
  module Rdap
    # The IANA RDAP bootstrap file for domains (spec 015), cached for 24 hours.
    class Bootstrap
      URL = "https://data.iana.org/rdap/dns.json".freeze
      CACHE_KEY = "rdap/bootstrap/dns".freeze

      # The RDAP base URL for a TLD, with a trailing slash, or nil when the TLD has no RDAP server.
      def base_url_for(tld)
        services[tld.to_s.downcase]
      end

      private

      def services
        @services ||= Rails.cache.fetch(CACHE_KEY, expires_in: 24.hours) { download }
      end

      # { "com" => "https://rdap.verisign.com/com/v1/", ... }. HTTPS URLs only.
      def download
        status, body = Fetcher.get(URL, accept: "application/json")
        raise LookupError, "IANA bootstrap answered #{status}" unless status == 200

        JSON.parse(body).fetch("services").each_with_object({}) do |(tlds, urls), map|
          url = urls.find { it.start_with?("https://") } or next
          url = "#{url}/" unless url.end_with?("/")
          tlds.each { map[it.downcase] = url }
        end
      rescue JSON::ParserError, KeyError, TypeError => error
        raise LookupError, "Invalid IANA bootstrap file: #{error.message}"
      end
    end
  end
end
