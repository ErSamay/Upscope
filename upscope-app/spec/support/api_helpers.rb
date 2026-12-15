# Requests to the public API (spec 030).
module ApiHelpers
  def api_headers(raw_key)
    { "Authorization" => "Bearer #{raw_key}", "Content-Type" => "application/json", "Accept" => "application/json" }
  end

  def json
    response.parsed_body
  end
end

RSpec.configure do |config|
  config.include ApiHelpers, type: :request
end
