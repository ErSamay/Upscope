# == Schema Information
#
# Table name: alert_deliveries
# Database name: primary
#
#  id                 :bigint           not null, primary key
#  attempts           :integer          default(0), not null
#  deliver_after      :datetime
#  error_message      :string
#  event              :string           not null
#  sent_at            :datetime
#  sequence           :integer          default(0), not null
#  status             :string           default("pending"), not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  account_id         :bigint           not null
#  alert_channel_id   :bigint           not null
#  alert_storm_id     :bigint
#  expiry_reminder_id :bigint
#  incident_id        :bigint
#
# Indexes
#
#  index_alert_deliveries_on_account_id_and_created_at  (account_id,created_at DESC)
#  index_alert_deliveries_on_alert_channel_id           (alert_channel_id)
#  index_alert_deliveries_on_expiry_reminder_id         (expiry_reminder_id)
#  index_alert_deliveries_reminder_uniqueness           (expiry_reminder_id,alert_channel_id) UNIQUE WHERE (expiry_reminder_id IS NOT NULL)
#  index_alert_deliveries_storm_uniqueness              (alert_storm_id,alert_channel_id,event) UNIQUE WHERE (alert_storm_id IS NOT NULL)
#  index_alert_deliveries_uniqueness                    (incident_id,alert_channel_id,event,sequence) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#  fk_rails_...  (alert_channel_id => alert_channels.id) ON DELETE => cascade
#  fk_rails_...  (alert_storm_id => alert_storms.id) ON DELETE => cascade
#  fk_rails_...  (expiry_reminder_id => expiry_reminders.id) ON DELETE => cascade
#  fk_rails_...  (incident_id => incidents.id) ON DELETE => cascade
#
FactoryBot.define do
  factory :alert_delivery do
    incident
    account { incident.account }
    alert_channel { association(:alert_channel, membership: association(:membership, account: incident.account)) }
    event { "down" }
  end
end
