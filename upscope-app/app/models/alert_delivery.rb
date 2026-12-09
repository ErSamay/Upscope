# One alert to one channel for one incident event (spec 007). Created by Alerting::Dispatch,
# sent by Alerting::DeliverAlertJob. sequence 0 is the first alert; spec 019 uses 1, 2, ... for repeats.
# == Schema Information
#
# Table name: alert_deliveries
# Database name: primary
#
#  id               :bigint           not null, primary key
#  attempts         :integer          default(0), not null
#  error_message    :string
#  event            :string           not null
#  sent_at          :datetime
#  sequence         :integer          default(0), not null
#  status           :string           default("pending"), not null
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  account_id       :bigint           not null
#  alert_channel_id :bigint           not null
#  incident_id      :bigint           not null
#
# Indexes
#
#  index_alert_deliveries_on_account_id_and_created_at  (account_id,created_at DESC)
#  index_alert_deliveries_on_alert_channel_id           (alert_channel_id)
#  index_alert_deliveries_uniqueness                    (incident_id,alert_channel_id,event,sequence) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#  fk_rails_...  (alert_channel_id => alert_channels.id) ON DELETE => cascade
#  fk_rails_...  (incident_id => incidents.id) ON DELETE => cascade
#
class AlertDelivery < ApplicationRecord
  ERROR_MESSAGE_LIMIT = 500

  belongs_to :account
  belongs_to :incident
  belongs_to :alert_channel

  # event_down?, event_up?. The prefix keeps AlertDelivery.down from reading like a check status.
  enum :event, { down: "down", up: "up" }, prefix: true, validate: true
  enum :status, { pending: "pending", sent: "sent", failed: "failed", skipped: "skipped" }, validate: true

  validates :error_message, length: { maximum: ERROR_MESSAGE_LIMIT }
end
