# Encrypted request secrets of HTTP and keyword checks (spec 016): headers, body and basic auth.
class Check::Secrets::Http
  include ActiveModel::Model
  include ActiveModel::Attributes

  MAX_HEADERS = 20
  NAME_MAX = 100
  VALUE_MAX = 2000
  BODY_MAX_BYTES = 10_000
  AUTH_MAX = 200
  # RFC 7230 token characters.
  HEADER_NAME = /\A[!#$%&'*+.^_`|~0-9A-Za-z-]+\z/
  FORBIDDEN = %w[host content-length transfer-encoding connection upgrade te trailer].freeze

  attribute :headers, default: -> { [] }
  attribute :body, :string
  attribute :auth_username, :string
  attribute :auth_password, :string

  validates :auth_username, :auth_password, length: { maximum: AUTH_MAX }
  validate :headers_valid
  validate :body_size
  validate :password_needs_username

  def self.permitted = attribute_names.map(&:to_sym)

  # Rows of { "name", "value" }, blank rows dropped. Accepts an array or a hash of rows (form params).
  def headers=(value)
    rows = value.is_a?(Hash) ? value.values : Array(value)
    super(rows.filter_map do |row|
      row = row.to_h.stringify_keys
      name = row["name"].to_s.strip
      header_value = row["value"].to_s.strip
      { "name" => name, "value" => header_value } unless name.empty? && header_value.empty?
    end)
  end

  def basic_auth
    [ auth_username, auth_password.to_s ] if auth_username.present?
  end

  def to_h
    { "headers" => headers.presence, "body" => body.presence, "auth_username" => auth_username.presence,
      "auth_password" => (auth_password.presence if auth_username.present?) }.compact
  end

  private

  def headers_valid
    return errors.add(:headers, :too_many, count: MAX_HEADERS) if headers.size > MAX_HEADERS

    headers.each do |header|
      name = header["name"]
      next errors.add(:headers, :invalid_name, name: name.truncate(40)) unless name.match?(HEADER_NAME) && name.length <= NAME_MAX
      next errors.add(:headers, :forbidden_name, name: name) if forbidden?(name)
      next errors.add(:headers, :value_too_long, name: name) if header["value"].length > VALUE_MAX

      errors.add(:headers, :invalid_value, name: name) if header["value"].match?(/[\r\n]/)
    end
  end

  def forbidden?(name)
    FORBIDDEN.include?(name.downcase) || name.downcase.start_with?("proxy-")
  end

  def body_size
    errors.add(:body, :too_long_bytes, count: BODY_MAX_BYTES) if body.to_s.bytesize > BODY_MAX_BYTES
  end

  def password_needs_username
    errors.add(:auth_password, :needs_username) if auth_password.present? && auth_username.blank?
  end
end
