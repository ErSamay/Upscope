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
FactoryBot.define do
  factory :maintenance_window do
    account
    name { "Database upgrade" }
    kind { "once" }
    starts_on { Date.new(2026, 12, 13) }
    start_time { "02:00" }
    duration_minutes { 120 }
    time_zone { "Etc/UTC" }
    applies_to_all { true }
  end

  factory :check_maintenance do
    check
    started_at { 10.minutes.ago }
  end
end
