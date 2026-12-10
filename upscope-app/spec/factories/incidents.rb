# == Schema Information
#
# Table name: incidents
# Database name: primary
#
#  id             :bigint           not null, primary key
#  cause_code     :string           not null
#  cause_message  :string
#  details        :jsonb            not null
#  resolution     :string
#  resolved_at    :datetime
#  started_at     :datetime         not null
#  status_code    :integer
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  account_id     :bigint           not null
#  alert_storm_id :bigint
#  check_id       :bigint           not null
#
# Indexes
#
#  index_incidents_on_account_id_and_started_at  (account_id,started_at DESC)
#  index_incidents_on_alert_storm_id             (alert_storm_id)
#  index_incidents_on_check_id_and_started_at    (check_id,started_at DESC)
#  index_incidents_one_open_per_check            (check_id) UNIQUE WHERE (resolved_at IS NULL)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#  fk_rails_...  (alert_storm_id => alert_storms.id) ON DELETE => nullify
#  fk_rails_...  (check_id => checks.id) ON DELETE => cascade
#
FactoryBot.define do
  factory :incident do
    check
    account { check.account }
    started_at { 10.minutes.ago }
    cause_code { "timeout" }
    cause_message { "Timed out after 30 seconds" }

    trait :resolved do
      resolved_at { 2.minutes.ago }
      resolution { "recovered" }
    end
  end
end
