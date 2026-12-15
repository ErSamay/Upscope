# One thing Upscope watches. Users call it a "monitor" (docs/decisions/0001).
# Types come from Monitoring::CheckTypes (spec 011). The engine (spec 005) writes status and scheduling columns.
# == Schema Information
#
# Table name: checks
# Database name: primary
#
#  id                      :bigint           not null, primary key
#  consecutive_failures    :integer          default(0), not null
#  domain_checked_at       :datetime
#  domain_expires_at       :datetime
#  domain_expiry_reminders :boolean          default(TRUE), not null
#  domain_lookup_error     :string
#  domain_lookup_status    :string
#  domain_name             :string
#  first_failure_at        :datetime
#  heartbeat_token         :string
#  interval_seconds        :integer          default(300), not null
#  kind                    :string           default("http"), not null
#  last_checked_at         :datetime
#  last_response_time_ms   :integer
#  name                    :string           not null
#  next_check_at           :datetime
#  secret_settings         :text
#  settings                :jsonb            not null
#  ssl_checked_at          :datetime
#  ssl_expires_at          :datetime
#  ssl_expiry_reminders    :boolean          default(TRUE), not null
#  ssl_issuer              :string
#  ssl_subject             :string
#  status                  :string           default("pending"), not null
#  status_changed_at       :datetime
#  target                  :string
#  timeout_seconds         :integer          default(30), not null
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  account_id              :bigint           not null
#  check_group_id          :bigint
#
# Indexes
#
#  index_checks_on_account_id_and_name    (account_id, lower((name)::text))
#  index_checks_on_account_id_and_status  (account_id,status)
#  index_checks_on_check_group_id         (check_group_id)
#  index_checks_on_heartbeat_token        (heartbeat_token) UNIQUE WHERE (heartbeat_token IS NOT NULL)
#  index_checks_on_next_check_at_active   (next_check_at) WHERE ((status)::text <> ALL ((ARRAY['paused'::character varying, 'maintenance'::character varying])::text[]))
#  index_checks_on_search                 ((((lower((name)::text) || ' '::text) || lower((target)::text))) gin_trgm_ops) USING gin
#  index_checks_on_search_null_safe       ((((lower((name)::text) || ' '::text) || lower((COALESCE(target, ''::character varying))::text))) gin_trgm_ops) USING gin
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id)
#  fk_rails_...  (check_group_id => check_groups.id) ON DELETE => nullify
#
class Check < ApplicationRecord
  INTERVALS = [ 30, 60, 120, 300, 600, 900, 1800, 3600 ].freeze
  TIMEOUTS = [ 5, 10, 15, 30, 45, 60 ].freeze

  include TypedSettings
  include GroupsAndTags

  belongs_to :account
  # No dependent: results have no foreign key and age out with their partition. The database cascades stats.
  has_many :check_results # rubocop:disable Rails/HasManyOrHasOneDependent
  has_many :hourly_stats, class_name: "CheckStatHourly" # rubocop:disable Rails/HasManyOrHasOneDependent
  has_many :daily_stats, class_name: "CheckStatDaily" # rubocop:disable Rails/HasManyOrHasOneDependent
  # The database cascades incidents and their events (spec 006).
  has_many :incidents # rubocop:disable Rails/HasManyOrHasOneDependent
  has_one :open_incident, -> { ongoing }, class_name: "Incident", inverse_of: :check # rubocop:disable Rails/HasManyOrHasOneDependent
  # Paused periods, excluded from uptime (spec 009). The database cascades them.
  has_many :pauses, class_name: "CheckPause" # rubocop:disable Rails/HasManyOrHasOneDependent
  # Spec 024. The database cascades them.
  has_many :maintenances, class_name: "CheckMaintenance" # rubocop:disable Rails/HasManyOrHasOneDependent
  # Expiry reminders sent or skipped (spec 015). The database cascades them.
  has_many :expiry_reminders # rubocop:disable Rails/HasManyOrHasOneDependent
  # Set through Alerting::SyncCheckChannels only (spec 007).
  has_many :check_alert_channels, dependent: :delete_all
  has_many :alert_channels, through: :check_alert_channels
  has_many :status_page_checks # rubocop:disable Rails/HasManyOrHasOneDependent -- the database cascades them

  enum :kind, Monitoring::CheckTypes::ALL.to_h { [ it.key.to_sym, it.key ] }, validate: true
  enum :status, {
    pending: "pending", up: "up", verifying: "verifying", down: "down", paused: "paused", maintenance: "maintenance"
  }, validate: true

  normalizes :target, with: ->(value) { value.strip }
  normalizes :name, with: ->(value) { value.strip }

  # clear_target first, so a heartbeat is never named after a submitted URL.
  before_validation :clear_target, if: -> { target_kind == :none }
  before_validation :default_name, on: :create

  validates :name, presence: true, length: { maximum: 100 }
  # Only URL and host types have a target (heartbeats do not, spec 014). The format rule is in Check::TypedSettings.
  validates :target, presence: true, length: { maximum: 2048 }, if: -> { target_kind.in?(%i[url host]) }
  validates :interval_seconds, inclusion: { in: INTERVALS }
  validates :timeout_seconds, inclusion: { in: TIMEOUTS }
  validate :timeout_shorter_than_interval, unless: -> { target_kind == :none }
  # Spec 031. Checked only on change, so a downgrade never blocks unrelated edits.
  validate :interval_allowed_by_plan, if: -> { account && (new_record? || interval_seconds_changed?) }
  validate :custom_http_allowed_by_plan, if: -> { account && (new_record? || settings_changed? || secret_settings_changed?) }

  scope :ordered, -> { order(Arel.sql("lower(name)"), :id) }

  # 24 random bytes, 32 URL-safe characters (spec 014).
  def self.generate_heartbeat_token
    SecureRandom.urlsafe_base64(24)
  end

  # The URL a heartbeat job calls. Host and protocol come from the mailer URL options (https in production).
  def heartbeat_url
    return nil if heartbeat_token.blank?

    Rails.application.routes.url_helpers.heartbeat_url(token: heartbeat_token,
                                                        **Rails.application.config.action_mailer.default_url_options)
  end

  # The target as people read it: the URL, the host, or host:port for port checks ([addr]:port for IPv6, spec 013).
  def display_target
    port_number = port? && typed_settings.port
    return target unless port_number

    "#{target.include?(':') ? "[#{target}]" : target}:#{port_number}"
  end

  # The host name or IP the check talks to, or nil (heartbeats, invalid URLs).
  def target_host
    case target_kind
    when :url then URI.parse(target.to_s).hostname.presence
    when :host then target.presence
    end
  rescue URI::InvalidURIError
    nil
  end

  # The detail page shows an SSL card for https URLs and a domain card for names that are not IPs (spec 015).
  def ssl_expiry_applies?
    target_kind == :url && target.to_s.downcase.start_with?("https://")
  end

  def domain_expiry_applies?
    Monitoring::DomainName.registrable(target_host).present?
  end

  # Called by the controller only when interval_seconds changed, so a shorter interval starts soon.
  def reschedule_for_new_interval
    self.next_check_at = [ next_check_at, Time.current + interval_seconds.to_i.seconds ].compact.min
  end

  # Non-default method, headers, body or basic auth (spec 016) need the custom_http feature (spec 031).
  def custom_http_used?
    return false unless typed_secrets

    typed_settings.http_method != "GET" || typed_secrets.headers.any? || typed_secrets.body.present? || typed_secrets.basic_auth.present?
  end

  private

  def clear_target
    self.target = nil
  end

  def default_name
    return if name.present? || target.blank?

    self.name = target_kind == :url ? URI.parse(target).host : display_target
  rescue URI::InvalidURIError
    nil
  end

  def timeout_shorter_than_interval
    return unless timeout_seconds.is_a?(Integer) && interval_seconds.is_a?(Integer)

    errors.add(:timeout_seconds, :shorter_than_interval) if timeout_seconds >= interval_seconds
  end

  def interval_allowed_by_plan
    minimum = account.plan_gate.limit(:min_interval_seconds)
    return if interval_seconds.nil? || interval_seconds >= minimum

    errors.add(:interval_seconds, :plan_minimum, label: Checks::IntervalLabel.duration(minimum))
  end

  def custom_http_allowed_by_plan
    errors.add(:base, :plan_custom_http) if custom_http_used? && !account.plan_gate.feature?(:custom_http)
  end
end
