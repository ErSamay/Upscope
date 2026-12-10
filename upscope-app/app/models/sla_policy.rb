# A named promise (spec 029): a target uptime, a warning level and a period, over all monitors or chosen groups.
# == Schema Information
#
# Table name: sla_policies
# Database name: primary
#
#  id                        :bigint           not null, primary key
#  covers_all                :boolean          default(TRUE), not null
#  last_verdict              :string
#  last_verdict_period_start :date
#  name                      :string(100)      not null
#  period                    :string           default("monthly"), not null
#  target_percent            :decimal(6, 3)    not null
#  warning_percent           :decimal(6, 3)    not null
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  account_id                :bigint           not null
#
# Indexes
#
#  index_sla_policies_on_account_id  (account_id)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#
class SlaPolicy < ApplicationRecord
  TARGET_RANGE = (90..99.999)
  PERIOD_LENGTHS = { "monthly" => 1.month, "quarterly" => 3.months, "yearly" => 1.year }.freeze

  belongs_to :account
  has_many :sla_policy_groups # rubocop:disable Rails/HasManyOrHasOneDependent -- the database cascades them
  has_many :check_groups, through: :sla_policy_groups

  enum :period, { monthly: "monthly", quarterly: "quarterly", yearly: "yearly" }, validate: true

  normalizes :name, with: ->(name) { name.squish }

  validates :name, presence: true, length: { maximum: 100 }
  validates :target_percent, numericality: { greater_than_or_equal_to: TARGET_RANGE.begin, less_than_or_equal_to: TARGET_RANGE.end }
  validates :warning_percent, numericality: { less_than_or_equal_to: 100 }
  validate :warning_above_target
  validate :groups_in_account

  # All the workspace's monitors, or those in the chosen groups. No groups left: no monitors.
  def checks
    covers_all ? account.checks : account.checks.where(check_group_id: sla_policy_groups.select(:check_group_id))
  end

  # The calendar month, quarter or year around now, in the workspace timezone.
  def current_period(now = Time.current)
    local = now.in_time_zone(account.timezone)
    start = { "monthly" => local.beginning_of_month, "quarterly" => local.beginning_of_quarter,
              "yearly" => local.beginning_of_year }.fetch(period)
    start...(start + PERIOD_LENGTHS.fetch(period))
  end

  # The n completed periods before the current one, newest first.
  def previous_periods(count, now = Time.current)
    length = PERIOD_LENGTHS.fetch(period)
    start = current_period(now).begin
    (1..count).map { |n| (start - (length * n))...(start - (length * (n - 1))) }
  end

  private

  def warning_above_target
    return if target_percent.nil? || warning_percent.nil? || warning_percent > target_percent

    errors.add(:warning_percent, :above_target)
  end

  def groups_in_account
    return if covers_all || check_groups.all? { it.account_id == account_id }

    errors.add(:check_groups, :invalid)
  end
end
