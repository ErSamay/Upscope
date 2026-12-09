FactoryBot.define do
  factory :check_pause do
    check
    started_at { 1.hour.ago }
  end
end
