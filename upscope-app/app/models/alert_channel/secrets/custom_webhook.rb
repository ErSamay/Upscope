# Encrypted secrets of a webhook channel (spec 018): the URL, extra headers and the signing secret.
# The signing secret is generated, never user input.
class AlertChannel::Secrets::CustomWebhook
  include ActiveModel::Model
  include ActiveModel::Attributes

  MAX_HEADERS = 10
  RESERVED_HEADERS = %w[content-type user-agent x-upscope-*].freeze

  attribute :webhook_url, :string
  attribute :headers, default: -> { [] }
  attribute :signing_secret, :string

  validates :headers, header_list: { max: MAX_HEADERS, reserved: RESERVED_HEADERS }

  def self.generate_signing_secret = "whsec_#{SecureRandom.urlsafe_base64(32)}"

  def webhook_url=(value)
    super(value.to_s.gsub(/\s+/, "").presence)
  end

  def headers=(value)
    super(HeaderListValidator.normalize(value))
  end

  def to_h
    { "webhook_url" => webhook_url, "headers" => headers.presence, "signing_secret" => signing_secret }.compact
  end
end
