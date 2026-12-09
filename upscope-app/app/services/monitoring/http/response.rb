module Monitoring
  module Http
    # The final response of Monitoring::Http::Client, after redirects.
    Response = Data.define(:status, :headers, :body, :final_url, :redirects, :resolved_ip, :elapsed_ms)
  end
end
