module Monitoring
  module Rdap
    # Looks up when a domain expires (spec 015), from the "expiration" event of the RDAP reply.
    class Client
      ACCEPT = "application/rdap+json".freeze

      def initialize(bootstrap: Bootstrap.new)
        @bootstrap = bootstrap
      end

      # Returns a Time, or raises Unsupported, NotFound or LookupError.
      def expiration_for(domain)
        domain = DomainName.registrable(domain) or raise LookupError, "Not a registrable domain: #{domain}"
        base = @bootstrap.base_url_for(domain.split(".").last)
        raise Unsupported, "No RDAP server for .#{domain.split('.').last}" if base.nil?

        status, body = Fetcher.get("#{base}domain/#{domain}", accept: ACCEPT)
        raise NotFound, "#{domain} was not found" if status == 404
        raise LookupError, "RDAP answered #{status}" unless status == 200

        expiration(body)
      end

      private

      def expiration(body)
        event = Array(JSON.parse(body)["events"]).find { it["eventAction"] == "expiration" }
        raise LookupError, "No expiration date in the RDAP reply" if event.nil?

        Time.iso8601(event.fetch("eventDate")).utc
      rescue JSON::ParserError, ArgumentError, KeyError, TypeError => error
        raise LookupError, "Invalid RDAP reply: #{error.message}"
      end
    end
  end
end
