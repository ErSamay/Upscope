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
