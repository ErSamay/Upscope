# Which channels a check alerts (spec 007). Set only through Alerting::SyncCheckChannels.
# == Schema Information
#
# Table name: check_alert_channels
# Database name: primary
#
#  id               :bigint           not null, primary key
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
class CheckAlertChannel < ApplicationRecord
  belongs_to :check
  belongs_to :alert_channel

  validates :alert_channel_id, uniqueness: { scope: :check_id }
  validate :same_account

  private

  def same_account
    return if check.nil? || alert_channel.nil? || check.account_id == alert_channel.account_id

    errors.add(:alert_channel, :invalid)
  end
end
