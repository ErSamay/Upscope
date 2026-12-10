# A token emailed as a link and stored only as its SHA-256 digest (specs 026 and 027).
# The raw token reaches the mail job sealed (encrypted and signed), so the job queue never holds it in clear.
#
#   raw = record.generate_token   # sets token_digest and expires_at
#   Model.find_by_token(raw)
#   Model.seal(raw) / Model.unseal(sealed)
module DigestToken
  extend ActiveSupport::Concern

  included do
    validates :token_digest, :expires_at, presence: true
  end

  class_methods do
    # How long a link works. Each model sets it.
    def token_valid_for(duration = nil)
      duration ? @token_valid_for = duration : @token_valid_for
    end

    def digest(raw)
      OpenSSL::Digest::SHA256.hexdigest(raw.to_s)
    end

    def find_by_token(raw)
      return nil if raw.blank? || raw.length > 100

      find_by(token_digest: digest(raw))
    end

    def seal(raw)
      token_encryptor.encrypt_and_sign(raw, expires_in: token_valid_for, purpose: model_name.singular)
    end

    def unseal(sealed)
      token_encryptor.decrypt_and_verify(sealed, purpose: model_name.singular)
    end

    private

    def token_encryptor
      key = Rails.application.key_generator.generate_key("#{model_name.singular} token", ActiveSupport::MessageEncryptor.key_len)
      ActiveSupport::MessageEncryptor.new(key)
    end
  end

  # Sets a new token and expiry and returns the raw token. The old link stops working.
  def generate_token
    raw = SecureRandom.urlsafe_base64(32)
    self.token_digest = self.class.digest(raw)
    self.expires_at = self.class.token_valid_for.from_now
    raw
  end

  def expired?
    expires_at.past?
  end
end
