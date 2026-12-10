# One alert to one channel for one incident event (spec 007). Created by Alerting::Dispatch,
# sent by Alerting::DeliverAlertJob. sequence 0 is the first alert; spec 019 uses 1, 2, ... for repeats.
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
class AlertDelivery < ApplicationRecord
  ERROR_MESSAGE_LIMIT = 500

  belongs_to :account
  # Exactly one source: an incident (down, up), an expiry reminder (spec 015) or an alert storm (spec 020).
  # The database checks it too.
  belongs_to :incident, optional: true
  belongs_to :expiry_reminder, optional: true
  belongs_to :alert_storm, optional: true
  belongs_to :alert_channel

  # event_down?, event_up?. The prefix keeps AlertDelivery.down from reading like a check status.
  enum :event, { down: "down", up: "up", ssl_expiry: "ssl_expiry", domain_expiry: "domain_expiry",
                 storm_started: "storm_started", storm_ended: "storm_ended" }, prefix: true, validate: true
  # cancelled: a delayed down alert whose incident ended first (spec 019).
  enum :status, { pending: "pending", sent: "sent", failed: "failed", skipped: "skipped", cancelled: "cancelled" }, validate: true

  validates :error_message, length: { maximum: ERROR_MESSAGE_LIMIT }
  validate :exactly_one_source

  def source
    incident || expiry_reminder || alert_storm
  end

  private

  def exactly_one_source
    errors.add(:base, :one_source) unless [ incident, expiry_reminder, alert_storm ].count(&:present?) == 1
  end
end
