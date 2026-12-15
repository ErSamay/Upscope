# Where alerts go (spec 007). Email channels belong to one member of the account: Upscope never emails
# free-form addresses. Chat kinds (spec 017) keep their webhook URL encrypted in secret_config, and are
# disabled when the provider says the webhook is gone. Telegram keeps chat_id and chat_title in config.
# == Schema Information
#
# Table name: alert_channels
# Database name: primary
#
#  id                   :bigint           not null, primary key
#  config               :jsonb            not null
#  disabled_at          :datetime
#  disabled_reason      :string(255)
#  kind                 :string           not null
#  link_code            :string
#  link_code_expires_at :datetime
#  name                 :string           not null
#  notify_down          :boolean          default(TRUE), not null
#  notify_expiry        :boolean          default(TRUE), not null
#  notify_up            :boolean          default(TRUE), not null
#  secret_config        :text
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  account_id           :bigint           not null
#  membership_id        :bigint
#
# Indexes
#
#  index_alert_channels_on_account_id             (account_id)
#  index_alert_channels_on_link_code              (link_code) UNIQUE WHERE (link_code IS NOT NULL)
#  index_alert_channels_one_email_per_membership  (membership_id) UNIQUE WHERE ((kind)::text = 'email'::text)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#  fk_rails_...  (membership_id => memberships.id) ON DELETE => cascade
#
class AlertChannel < ApplicationRecord
  NAME_MAX = 100
  LINK_CODE_TTL = 1.hour
  URL_MAX = 2048

  belongs_to :account
  belongs_to :membership, optional: true
  has_many :check_alert_channels, dependent: :delete_all
  has_many :checks, through: :check_alert_channels
  has_many :alert_deliveries # rubocop:disable Rails/HasManyOrHasOneDependent -- the database cascades them

  enum :kind, Alerting::ChannelTypes.enum_values, validate: true

  # JSON by hand on a text column, like Check#secret_settings (spec 016).
  encrypts :secret_config

  before_validation :apply_secret
  before_validation :ensure_signing_secret, if: :webhook?
  before_save :enable_when_url_changed

  validates :name, presence: true, length: { maximum: 255 }
  validates :name, length: { maximum: NAME_MAX }, unless: :email?
  validates :membership, presence: true, if: :email?
  validate :webhook_url_valid, if: :webhook_url_kind?
  validate :secrets_valid

  scope :ordered, -> { order(:name, :id) }
  # Not disabled, and for Telegram linked to a chat.
  scope :active, -> { where(disabled_at: nil).where("alert_channels.kind <> 'telegram' OR alert_channels.config ? 'chat_id'") }

  def self.generate_link_code = SecureRandom.alphanumeric(32)

  def channel_type
    Alerting::ChannelTypes.find!(kind)
  end

  # event is down, up, ssl_expiry or domain_expiry (spec 015). Inactive channels want nothing (spec 017).
  def wants?(event)
    wanted = case event.to_s
    # A channel that wants down alerts wants storm alerts (spec 020).
    when "down", "storm_started", "storm_ended" then notify_down
    when "up" then notify_up
    when "ssl_expiry", "domain_expiry" then notify_expiry
    else raise ArgumentError, "Unknown alert event: #{event}"
    end
    wanted && active?
  end

  def active?
    disabled_at.nil? && (!telegram? || chat_id.present?)
  end

  # :active, :disabled or :waiting (Telegram not linked yet).
  def state
    return :disabled if disabled_at
    return :waiting if telegram? && chat_id.blank?

    :active
  end

  # Webhook channels switched off by a plan downgrade (spec 031), switched on again by an upgrade.
  PLAN_DISABLED_REASON = "plan"

  def disable!(reason)
    update_columns(disabled_at: Time.current, disabled_reason: reason.to_s.truncate(255), updated_at: Time.current)
  end

  def enable!
    update_columns(disabled_at: nil, disabled_reason: nil, updated_at: Time.current) if disabled_at
  end

  # The member's current address, which may differ from name after an email change.
  def email_address
    membership&.user&.email
  end

  def chat_id = config["chat_id"]

  def link_code_valid?(now = Time.current)
    link_code.present? && link_code_expires_at.present? && link_code_expires_at > now
  end

  def new_link_code!
    update!(link_code: self.class.generate_link_code, link_code_expires_at: LINK_CODE_TTL.from_now)
  end

  def secret_hash
    JSON.parse(secret_config.presence || "{}")
  end

  def secret_hash=(hash)
    self.secret_config = hash.presence&.to_json
  end

  def typed_secrets
    klass = Alerting::ChannelTypes.find(kind)&.secrets_class&.constantize
    klass&.new(secret_hash.slice(*klass.attribute_names))
  end

  def webhook_url = typed_secrets&.webhook_url

  # https://hooks.slack.com/services/T0…WXYZ: the host and the first path segments stay, the rest is hidden.
  def masked_webhook_url
    url = webhook_url
    return nil if url.blank?

    uri = URI.parse(url)
    prefix = Alerting::ChannelTypes.find!(kind).url_rule&.constantize&.const_get(:PATH_PREFIX) || "/"
    shown = uri.path.to_s.start_with?(prefix) ? prefix : "/"
    "#{uri.scheme}://#{uri.host}#{shown}#{url.delete_prefix("#{uri.scheme}://#{uri.host}#{shown}")[0, 2]}…#{url[-4..]}"
  rescue URI::Error
    "…#{url[-4..]}"
  end

  def signing_secret = typed_secrets&.try(:signing_secret)

  # Replaces the webhook signing secret at once (spec 018). Requests signed with the old one stop verifying.
  def rotate_signing_secret!
    update!(secret_hash: secret_hash.merge("signing_secret" => AlertChannel::Secrets::CustomWebhook.generate_signing_secret))
  end

  # Errors on "secret.webhook_url" read the value through here when their message is built.
  def read_attribute_for_validation(attribute)
    attribute.to_s == "secret.webhook_url" ? webhook_url : super
  end

  # Form setter, applied before validation once kind is known. A blank URL keeps the stored one.
  def secret=(value)
    @raw_secret = value.to_h.stringify_keys
  end

  private

  def webhook_url_kind?
    Alerting::ChannelTypes.find(kind)&.webhook_url?
  end

  def apply_secret
    return if @raw_secret.nil?

    klass = Alerting::ChannelTypes.find(kind)&.secrets_class&.constantize
    raw = @raw_secret
    @raw_secret = nil
    return if klass.nil?

    # Only the keys the form sent, cast by the secrets class. A blank URL keeps the stored one; the signing
    # secret is never user input. Sent headers replace the stored ones, even when every row was removed.
    given = raw.slice(*klass.attribute_names).except("signing_secret")
    typed = klass.new(given)
    incoming = given.keys.index_with { typed.public_send(it) }
    incoming.delete("webhook_url") if incoming["webhook_url"].blank?
    stored = secret_hash.slice(*klass.attribute_names)
    merged = klass.new(stored.merge(incoming)).to_h
    @url_changed = merged["webhook_url"] != stored["webhook_url"]
    self.secret_hash = merged
  end

  def ensure_signing_secret
    return if secret_hash["signing_secret"].present?

    self.secret_hash = secret_hash.merge("signing_secret" => AlertChannel::Secrets::CustomWebhook.generate_signing_secret)
  end

  def secrets_valid
    secrets = typed_secrets
    return if secrets.nil? || secrets.valid?

    secrets.errors.each { |error| errors.import(error, attribute: :"secret.#{error.attribute}") }
  end

  # Fixing the URL of a disabled channel turns it back on (spec 017).
  def enable_when_url_changed
    return unless @url_changed && persisted?

    self.disabled_at = nil
    self.disabled_reason = nil
    @url_changed = false
  end

  def webhook_url_valid
    url = webhook_url
    return errors.add(:"secret.webhook_url", :blank) if url.blank?
    return errors.add(:"secret.webhook_url", :too_long, count: URL_MAX) if url.length > URL_MAX

    return custom_url_valid(url) if webhook?

    uri = URI.parse(url)
    return errors.add(:"secret.webhook_url", :https_only) unless uri.is_a?(URI::HTTPS) && uri.host.present?
    return errors.add(:"secret.webhook_url", :credentials) if uri.userinfo

    rule = channel_type.url_rule.constantize
    errors.add(:"secret.webhook_url", rule.error_key(uri)) unless rule.valid?(uri)
  rescue URI::Error
    errors.add(:"secret.webhook_url", :invalid_url)
  end

  # Any endpoint (spec 018): https, or http too when private targets are allowed (local testing). No credentials,
  # no private address (UrlValidator, spec 004). Monitoring::TargetGuard checks DNS again at send time.
  def custom_url_valid(url)
    error = UrlValidator.error_for(url)
    return errors.add(:"secret.webhook_url", error == :url_credentials ? :credentials : error) if error
    return if URI.parse(url).scheme == "https" || UrlValidator.allow_private_targets?

    errors.add(:"secret.webhook_url", :https_only)
  end
end
