# Per-type settings and target rules for Check (spec 011).
# settings= keeps only the type's permitted keys and casts them. Because kind may be assigned after settings,
# the settings are cast again before validation with the final kind.
module Check::TypedSettings
  extend ActiveSupport::Concern

  included do
    before_validation :recast_settings
    validate :settings_valid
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

  def settings_valid
    return unless check_type_or_nil
    return if typed_settings.valid?

    typed_settings.errors.each { |error| errors.import(error, attribute: :"settings.#{error.attribute}") }
  end

  def kind_unchanged
    errors.add(:kind, :immutable) if will_save_change_to_kind?
  end
end
