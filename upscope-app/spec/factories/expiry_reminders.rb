# == Schema Information
#
# Table name: expiry_reminders
# Database name: primary
#
#  id          :bigint           not null, primary key
#  days_before :integer          not null
#  dispatched  :boolean          not null
#  expires_at  :datetime         not null
#  kind        :string           not null
#  created_at  :datetime         not null
#  account_id  :bigint           not null
#  check_id    :bigint           not null
#
# Indexes
#
#  index_expiry_reminders_on_account_id  (account_id)
#  index_expiry_reminders_uniqueness     (check_id,kind,expires_at,days_before) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#  fk_rails_...  (check_id => checks.id) ON DELETE => cascade
#
FactoryBot.define do
  factory :expiry_reminder do
    check
    account { check.account }
    kind { "ssl" }
    expires_at { 10.days.from_now }
    days_before { 14 }
    dispatched { true }
  end
end
