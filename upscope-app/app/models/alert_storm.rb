# Many incidents that opened together in one account (spec 020). While it is active, their alerts are held back
# and one storm alert goes out instead. Opened by Alerting::StormGuard, ended by Alerting::CloseStormsJob.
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
