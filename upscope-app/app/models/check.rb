# One thing Upscope watches. Users call it a "monitor" (docs/decisions/0001).
# Types come from Monitoring::CheckTypes (spec 011). The engine (spec 005) writes status and scheduling columns.
# == Schema Information
#
# Table name: checks
# Database name: primary
#
#  id                    :bigint           not null, primary key
#  consecutive_failures  :integer          default(0), not null
#  first_failure_at      :datetime
#  interval_seconds      :integer          default(300), not null
#  kind                  :string           default("http"), not null
#  last_checked_at       :datetime
#  last_response_time_ms :integer
#  name                  :string           not null
#  next_check_at         :datetime
#  settings              :jsonb            not null
#  status                :string           default("pending"), not null
#  status_changed_at     :datetime
#  target                :string           not null
#  timeout_seconds       :integer          default(30), not null
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  account_id            :bigint           not null
#
# Indexes
#
#  index_checks_on_account_id_and_name    (account_id, lower((name)::text))
#  index_checks_on_account_id_and_status  (account_id,status)
#  index_checks_on_next_check_at_active   (next_check_at) WHERE ((status)::text <> ALL ((ARRAY['paused'::character varying, 'maintenance'::character varying])::text[]))
#  index_checks_on_search                 ((((lower((name)::text) || ' '::text) || lower((target)::text))) gin_trgm_ops) USING gin
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id)
#
class Check < ApplicationRecord
  INTERVALS = [ 30, 60, 120, 300, 600, 900, 1800, 3600 ].freeze
  TIMEOUTS = [ 5, 10, 15, 30, 45, 60 ].freeze

  include TypedSettings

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
  # Set through Alerting::SyncCheckChannels only (spec 007).
  has_many :check_alert_channels, dependent: :delete_all
  has_many :alert_channels, through: :check_alert_channels

  enum :kind, Monitoring::CheckTypes::ALL.to_h { [ it.key.to_sym, it.key ] }, validate: true
  enum :status, {
    pending: "pending", up: "up", verifying: "verifying", down: "down", paused: "paused", maintenance: "maintenance"
  }, validate: true

  normalizes :target, with: ->(value) { value.strip }
  normalizes :name, with: ->(value) { value.strip }

  before_validation :default_name, on: :create

  validates :name, presence: true, length: { maximum: 100 }
  # The format rule depends on the type's target_kind (Check::TypedSettings).
  validates :target, presence: true, length: { maximum: 2048 }
  validates :interval_seconds, inclusion: { in: INTERVALS }
  validates :timeout_seconds, inclusion: { in: TIMEOUTS }
  validate :timeout_shorter_than_interval

  scope :ordered, -> { order(Arel.sql("lower(name)"), :id) }

  # The target as people read it: the URL, the host, or host:port for port checks ([addr]:port for IPv6, spec 013).
  def display_target
    port_number = port? && typed_settings.port
    return target unless port_number

    "#{target.include?(':') ? "[#{target}]" : target}:#{port_number}"
  end

  # Called by the controller only when interval_seconds changed, so a shorter interval starts soon.
  def reschedule_for_new_interval
    self.next_check_at = [ next_check_at, Time.current + interval_seconds.to_i.seconds ].compact.min
  end

  private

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
end
