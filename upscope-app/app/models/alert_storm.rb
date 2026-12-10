# Many incidents that opened together in one account (spec 020). While it is active, their alerts are held back
# and one storm alert goes out instead. Opened by Alerting::StormGuard, ended by Alerting::CloseStormsJob.
# == Schema Information
#
# Table name: alert_storms
# Database name: primary
#
#  id               :bigint           not null, primary key
#  ended_at         :datetime
#  incidents_count  :integer          default(0), not null
#  last_incident_at :datetime         not null
#  started_at       :datetime         not null
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  account_id       :bigint           not null
#
# Indexes
#
#  index_alert_storms_on_account_id_and_started_at  (account_id,started_at)
#  index_alert_storms_one_active                    (account_id) UNIQUE WHERE (ended_at IS NULL)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#
class AlertStorm < ApplicationRecord
  belongs_to :account
  has_many :incidents # rubocop:disable Rails/HasManyOrHasOneDependent -- the database nullifies them
  has_many :alert_deliveries # rubocop:disable Rails/HasManyOrHasOneDependent -- the database cascades them

  validates :started_at, :last_incident_at, presence: true

  scope :active, -> { where(ended_at: nil) }
  scope :ended, -> { where.not(ended_at: nil) }

  def active?
    ended_at.nil?
  end
end
