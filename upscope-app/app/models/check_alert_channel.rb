# Which channels a check alerts (spec 007), with the delay and repeat rule of each (spec 019, minutes, 0 = none).
# Set only through Alerting::SyncCheckChannels.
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
class CheckAlertChannel < ApplicationRecord
  DELAYS = [ 0, 1, 2, 3, 5, 10, 15, 30, 60 ].freeze
  REPEATS = [ 0, 5, 10, 15, 30, 60, 120, 360, 720, 1440 ].freeze

  belongs_to :check
  belongs_to :alert_channel

  validates :alert_channel_id, uniqueness: { scope: :check_id }
  validates :delay_minutes, inclusion: { in: DELAYS }
  validates :repeat_minutes, inclusion: { in: REPEATS }
  validate :same_account

  private

  def same_account
    return if check.nil? || alert_channel.nil? || check.account_id == alert_channel.account_id

    errors.add(:alert_channel, :invalid)
  end
end
