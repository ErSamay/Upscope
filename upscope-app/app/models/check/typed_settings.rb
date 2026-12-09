# Per-type settings, secrets and target rules for Check (spec 011, spec 016).
# settings= keeps only the type's permitted keys and casts them. Because kind may be assigned after settings,
# the settings are cast again before validation with the final kind. secret= works the same way, and is merged
# into the stored secrets: a blank password keeps the stored one (spec 016).
module Check::TypedSettings
  extend ActiveSupport::Concern

  included do
    # JSON by hand on a text column, so encryption wraps one string (spec 016).
    encrypts :secret_settings

    before_validation :recast_settings
    before_validation :apply_secret
    validate :settings_valid
    validate :secrets_valid
    validate :kind_unchanged, on: :update
    validates :target, url: true, if: -> { target_kind == :url }
    validates :target, host: true, if: -> { target_kind == :host }
  end

  # Raises KeyError for an unknown kind. Validations use check_type_or_nil.
  def check_type
    Monitoring::CheckTypes.find!(kind)
  end

  def target_kind
    check_type_or_nil&.target_kind
  end

  # The settings as an object of the type's settings class. Memoized until settings or kind change.
  def typed_settings
    key = [ kind, settings ]
    return @typed_settings if @typed_settings_key == key

    @typed_settings_key = key
    @typed_settings = build_typed_settings(settings)
  end

  def settings=(value)
    @raw_settings = value.to_h.stringify_keys
    super(cast_settings(@raw_settings))
  end

  def secret_hash
    JSON.parse(secret_settings.presence || "{}")
  end

  def secret_hash=(hash)
    self.secret_settings = hash.presence&.to_json
  end

  # The secrets as an object of the type's secrets class, or nil for types without secrets.
  def typed_secrets
    klass = check_type_or_nil&.secrets_class&.constantize
    return nil if klass.nil?
    return @typed_secrets if @typed_secrets_key == [ kind, secret_settings ]

    @typed_secrets_key = [ kind, secret_settings ]
    @typed_secrets = klass.new(secret_hash.slice(*klass.attribute_names))
  end

  # Form setter. Applied before validation, once kind is known.
  def secret=(value)
    @raw_secret = value.to_h.deep_stringify_keys
  end

  private

  def check_type_or_nil
    Monitoring::CheckTypes.find(kind)
  end

  def build_typed_settings(hash)
    klass = check_type.settings_class.constantize
    klass.new(hash.to_h.stringify_keys.slice(*klass.attribute_names))
  end

  def cast_settings(hash)
    return {} unless check_type_or_nil

    build_typed_settings(hash).to_h
  end

  def recast_settings
    self[:settings] = cast_settings(@raw_settings || settings || {})
  end

  # Blank password: keep the stored one, unless the username was cleared too (no auth then).
  def apply_secret
    return if @raw_secret.nil?

    klass = check_type_or_nil&.secrets_class&.constantize
    return self.secret_settings = nil if klass.nil?

    incoming = @raw_secret.slice(*klass.attribute_names)
    stored = secret_hash
    incoming["auth_password"] = stored["auth_password"] if incoming["auth_password"].blank? && incoming["auth_username"].present?
    @raw_secret = nil
    self.secret_hash = klass.new(stored.slice(*klass.attribute_names).merge(incoming)).to_h
  end

  def settings_valid
    return unless check_type_or_nil

    typed_settings.timeout_seconds = timeout_seconds if typed_settings.respond_to?(:timeout_seconds=)
    return if typed_settings.valid?

    typed_settings.errors.each { |error| errors.import(error, attribute: :"settings.#{error.attribute}") }
  end

  def secrets_valid
    return if typed_secrets.nil? || typed_secrets.valid?

    typed_secrets.errors.each { |error| errors.import(error, attribute: :"secret.#{error.attribute}") }
  end

  def kind_unchanged
    errors.add(:kind, :immutable) if will_save_change_to_kind?
  end
end
