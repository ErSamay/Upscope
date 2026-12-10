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
