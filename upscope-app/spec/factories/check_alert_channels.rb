FactoryBot.define do
  factory :check_alert_channel do
    alert_channel
    check { association(:check, account: alert_channel.account) }
  end
end
