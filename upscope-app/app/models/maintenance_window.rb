# Planned maintenance (spec 024): once, daily, weekly or monthly, in its own time zone. While a window covers a
# monitor, the monitor is not checked, raises no incidents and its time is left out of uptime.
# Maintenance::ApplyWindowsJob moves monitors in and out every minute.
# == Schema Information
#
# Table name: maintenance_windows
# Database name: primary
#
#  id               :bigint           not null, primary key
#  applies_to_all   :boolean          default(FALSE), not null
#  day_of_month     :integer
#  duration_minutes :integer          not null
#  enabled          :boolean          default(TRUE), not null
#  ends_on          :date
#  kind             :string           not null
#  name             :string(100)      not null
#  start_time       :time             not null
#  starts_on        :date             not null
#  time_zone        :string           not null
#  weekdays         :integer          default([]), not null, is an Array
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  account_id       :bigint           not null
#
# Indexes
#
#  index_maintenance_windows_on_account_id  (account_id)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#
class MaintenanceWindow < ApplicationRecord
  DURATION_MIN = 5
  DURATION_MAX = 1440
  ONCE_DURATION_MAX = 10_080

  belongs_to :account
  has_many :maintenance_window_checks, dependent: :delete_all, inverse_of: :maintenance_window
  has_many :checks, through: :maintenance_window_checks
  # Periods keep their history when the window goes; the database sets their window to null.
  has_many :check_maintenances # rubocop:disable Rails/HasManyOrHasOneDependent

  accepts_nested_attributes_for :maintenance_window_checks, allow_destroy: true

  enum :kind, { once: "once", daily: "daily", weekly: "weekly", monthly: "monthly" }, validate: true

  normalizes :name, with: -> { it.strip }

  before_validation :clear_unused_fields

  validates :name, presence: true, length: { maximum: 100 }
  validates :starts_on, :start_time, presence: true
  validates :time_zone, timezone: true
  validates :duration_minutes, numericality: { only_integer: true, greater_than_or_equal_to: DURATION_MIN }
  validates :duration_minutes, numericality: { less_than_or_equal_to: DURATION_MAX }, unless: :once?
  validates :duration_minutes, numericality: { less_than_or_equal_to: ONCE_DURATION_MAX }, if: :once?
  validates :day_of_month, numericality: { only_integer: true, in: 1..31 }, if: :monthly?
  validate :weekdays_valid, if: :weekly?
  validate :ends_on_after_start
  validate :checks_chosen
  validate :checks_in_account

  scope :enabled, -> { where(enabled: true) }

  def weekdays=(values)
    super(Array(values).compact_blank.map(&:to_i).uniq.sort)
  end

  def schedule = Maintenance::Schedule.new(self)

  def zone = ActiveSupport::TimeZone[time_zone] || ActiveSupport::TimeZone["Etc/UTC"]

  # The monitors this window covers now.
  def covered_checks
    applies_to_all ? account.checks : checks
  end

  # :active, :scheduled, :disabled or :ended.
  def state(now = Time.current)
    return :disabled unless enabled
    return :active if schedule.occurrence_at(now)

    schedule.next_occurrences(from: now, count: 1).any? ? :scheduled : :ended
  end

  private

  def clear_unused_fields
    self.weekdays = [] unless weekly?
    self.day_of_month = nil unless monthly?
    self.ends_on = nil if once?
  end

  def weekdays_valid
    if weekdays.empty? then errors.add(:weekdays, :blank)
    elsif weekdays.any? { !(0..6).cover?(it) } then errors.add(:weekdays, :inclusion)
    end
  end

  def ends_on_after_start
    errors.add(:ends_on, :before_start) if ends_on && starts_on && ends_on < starts_on
  end

  def checks_chosen
    return if applies_to_all

    errors.add(:maintenance_window_checks, :blank) if maintenance_window_checks.reject(&:marked_for_destruction?).empty?
  end

  def checks_in_account
    ids = maintenance_window_checks.reject(&:marked_for_destruction?).map(&:check_id).compact
    return if ids.empty? || account.nil?

    errors.add(:maintenance_window_checks, :foreign_check) if account.checks.where(id: ids).count != ids.uniq.size
  end
end
