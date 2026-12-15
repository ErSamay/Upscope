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
FactoryBot.define do
  factory :sla_policy do
    account
    sequence(:name) { |n| "SLA #{n}" }
    target_percent { 99.9 }
    warning_percent { 99.95 }
    period { "monthly" }
    covers_all { true }
  end
end
