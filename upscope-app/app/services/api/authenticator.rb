module Api
  # Turns an Authorization header into an active ApiKey, or nil (spec 030). Only the Bearer scheme is accepted.
  class Authenticator
    FORMAT = /\Aups_(live|test)_[1-9A-HJ-NP-Za-km-z]{32}\z/

    def initialize(header)
      @header = header.to_s
    end

    def call
      scheme, raw = @header.split(" ", 2)
      return nil unless scheme&.casecmp?("Bearer") && raw&.strip&.match?(FORMAT)

      ApiKey.active.includes(:account).find_by(token_digest: ApiKey.digest(raw.strip))
    end
  end
end
