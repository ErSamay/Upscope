module Monitoring
  # Saves the certificate seen on a run (spec 015). Called inside ApplyResult's transaction.
  # Writes the SSL columns only when they changed; ssl_checked_at always moves.
  class RecordCertificate
    def initialize(check, certificate, checked_at)
      @check = check
      @certificate = certificate.symbolize_keys
      @checked_at = checked_at
    end

    def call
      values = { ssl_expires_at: Time.iso8601(@certificate[:not_after]), ssl_issuer: @certificate[:issuer],
                 ssl_subject: @certificate[:subject] }
      changed = values.reject { |column, value| @check[column] == value }
      @check.update_columns(changed.merge(ssl_checked_at: @checked_at))
    end
  end
end
