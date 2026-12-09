FactoryBot.define do
  factory :alert_delivery do
    incident
    account { incident.account }
    alert_channel { association(:alert_channel, membership: association(:membership, account: incident.account)) }
    event { "down" }
  end
end
