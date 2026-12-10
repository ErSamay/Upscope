# == Schema Information
#
# Table name: alert_storms
# Database name: primary
#
#  id               :bigint           not null, primary key
#  ended_at         :datetime
#  incidents_count  :integer          default(0), not null
#  last_incident_at :datetime         not null
#  started_at       :datetime         not null
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  account_id       :bigint           not null
#
# Indexes
#
#  index_alert_storms_on_account_id_and_started_at  (account_id,started_at)
#  index_alert_storms_one_active                    (account_id) UNIQUE WHERE (ended_at IS NULL)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#
FactoryBot.define do
  factory :alert_storm do
    account
    started_at { 3.minutes.ago }
    last_incident_at { 1.minute.ago }
    incidents_count { 0 }

    trait :ended do
      ended_at { Time.current }
    end
  end
end
