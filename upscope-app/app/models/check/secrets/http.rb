# Encrypted request secrets of HTTP and keyword checks (spec 016): headers, body and basic auth.
class Check::Secrets::Http
  include ActiveModel::Model
  include ActiveModel::Attributes

  MAX_HEADERS = 20
  BODY_MAX_BYTES = 10_000
  AUTH_MAX = 200

  attribute :headers, default: -> { [] }
  attribute :body, :string
  attribute :auth_username, :string
  attribute :auth_password, :string

  validates :auth_username, :auth_password, length: { maximum: AUTH_MAX }
  validates :headers, header_list: { max: MAX_HEADERS }
  validate :body_size
  validate :password_needs_username

  def self.permitted = attribute_names.map(&:to_sym)

  # Rows of { "name", "value" }, blank rows dropped. Accepts an array or a hash of rows (form params).
  def headers=(value)
    super(HeaderListValidator.normalize(value))
  end

  def basic_auth
    [ auth_username, auth_password.to_s ] if auth_username.present?
  end

  def to_h
    { "headers" => headers.presence, "body" => body.presence, "auth_username" => auth_username.presence,
      "auth_password" => (auth_password.presence if auth_username.present?) }.compact
  end

  private

  def body_size
    errors.add(:body, :too_long_bytes, count: BODY_MAX_BYTES) if body.to_s.bytesize > BODY_MAX_BYTES
  end

  def password_needs_username
    errors.add(:auth_password, :needs_username) if auth_password.present? && auth_username.blank?
  end
end
