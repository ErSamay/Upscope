# A workspace. Owns every check, channel and page (spec 000 section 5).
# == Schema Information
#
# Table name: accounts
# Database name: primary
#
#  id                       :bigint           not null, primary key
#  name                     :string           not null
#  plan_key                 :string           default("free"), not null
#  storm_protection_enabled :boolean          default(FALSE), not null
#  storm_threshold_type     :string           default("count"), not null
#  storm_threshold_value    :integer          default(5), not null
#  storm_window_seconds     :integer          default(300), not null
#  timezone                 :string           default("Etc/UTC"), not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#
class Account < ApplicationRecord
  # Alert storm protection (spec 020).
  STORM_THRESHOLD_TYPES = %w[count percent].freeze
  STORM_COUNT_RANGE = (2..1000)
  STORM_PERCENT_RANGE = (1..100)
  STORM_WINDOWS = (60..900).step(60).to_a.freeze

  has_many :memberships, dependent: :destroy
  has_many :users, through: :memberships
  has_many :checks, dependent: :destroy
  has_many :incidents # rubocop:disable Rails/HasManyOrHasOneDependent -- the database cascades them
  has_many :alert_channels # rubocop:disable Rails/HasManyOrHasOneDependent -- the database cascades them
  has_many :alert_storms # rubocop:disable Rails/HasManyOrHasOneDependent -- the database cascades them
  has_many :status_pages # rubocop:disable Rails/HasManyOrHasOneDependent -- the database cascades them
  has_many :maintenance_windows # rubocop:disable Rails/HasManyOrHasOneDependent -- the database cascades them
  # Spec 025.
  has_many :check_groups # rubocop:disable Rails/HasManyOrHasOneDependent -- the database cascades them
  has_many :tags # rubocop:disable Rails/HasManyOrHasOneDependent -- the database cascades them
  # Spec 026.
  has_many :invitations # rubocop:disable Rails/HasManyOrHasOneDependent -- the database cascades them
  has_many :report_deliveries # rubocop:disable Rails/HasManyOrHasOneDependent -- the database cascades them
  has_many :sla_policies # rubocop:disable Rails/HasManyOrHasOneDependent -- the database cascades them
  has_many :api_keys, dependent: :delete_all

  validates :name, presence: true, length: { maximum: 100 }
  validates :timezone, timezone: true
  # Spec 031. Users never set it: it is in no permitted params. Plans::ChangePlan changes it.
  validates :plan_key, inclusion: { in: -> { Plans::Catalog.keys } }
  validates :storm_threshold_type, inclusion: { in: STORM_THRESHOLD_TYPES }
  validates :storm_window_seconds, inclusion: { in: STORM_WINDOWS }
  validates :storm_threshold_value, numericality: { only_integer: true, in: STORM_COUNT_RANGE }, if: -> { storm_threshold_type == "count" }
  validates :storm_threshold_value, numericality: { only_integer: true, in: STORM_PERCENT_RANGE }, if: -> { storm_threshold_type == "percent" }

  # How many incidents in the window open a storm. A percent is of the active monitors, rounded up, at least 2.
  # Spec 031. Memoized per instance; reset when the plan changes.
  def plan_gate
    @plan_gate = nil if @plan_gate_key != plan_key
    @plan_gate_key = plan_key
    @plan_gate ||= Plans::Gate.new(self)
  end

  def storm_threshold_for(active_checks_count)
    return storm_threshold_value if storm_threshold_type == "count"

    [ (active_checks_count * storm_threshold_value / 100.0).ceil, 2 ].max
  end
end
