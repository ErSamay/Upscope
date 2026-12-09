module Monitoring
  module Http
    # The final response of Monitoring::Http::Client, after redirects.
    # certificate is the Monitoring::Certificate of the first HTTPS hop, or nil (spec 015).
    Response = Data.define(:status, :headers, :body, :final_url, :redirects, :resolved_ip, :elapsed_ms, :certificate) do
      def initialize(certificate: nil, **attributes)
        super
      end
    end
  end
end
