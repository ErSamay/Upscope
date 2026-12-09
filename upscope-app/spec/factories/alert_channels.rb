FactoryBot.define do
  factory :alert_channel do
    membership
    account { membership.account }
    kind { "email" }
    name { membership.user.email }
  end
end
