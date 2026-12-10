# == Schema Information
#
# Table name: check_alert_channels
# Database name: primary
#
#  id               :bigint           not null, primary key
#  delay_minutes    :integer          default(0), not null
#  repeat_minutes   :integer          default(0), not null
#  created_at       :datetime         not null
#  alert_channel_id :bigint           not null
#  check_id         :bigint           not null
#
# Indexes
#
#  index_check_alert_channels_on_alert_channel_id               (alert_channel_id)
#  index_check_alert_channels_on_check_id_and_alert_channel_id  (check_id,alert_channel_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (alert_channel_id => alert_channels.id) ON DELETE => cascade
#  fk_rails_...  (check_id => checks.id) ON DELETE => cascade
#
FactoryBot.define do
  factory :check_alert_channel do
    alert_channel
    check { association(:check, account: alert_channel.account) }
  end
end
