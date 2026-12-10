# A period when a check was down (spec 006). Opened and resolved only by Incidents::OpenIncident
# and Incidents::ResolveIncident. The source of downtime for uptime math (spec 000 section 8).
# == Schema Information
#
# Table name: incidents
# Database name: primary
#
#  id             :bigint           not null, primary key
#  cause_code     :string           not null
#  cause_message  :string
#  details        :jsonb            not null
#  resolution     :string
#  resolved_at    :datetime
#  started_at     :datetime         not null
#  status_code    :integer
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  account_id     :bigint           not null
#  alert_storm_id :bigint
#  check_id       :bigint           not null
#
# Indexes
#
#  index_incidents_on_account_id_and_started_at  (account_id,started_at DESC)
#  index_incidents_on_alert_storm_id             (alert_storm_id)
#  index_incidents_on_check_id_and_started_at    (check_id,started_at DESC)
#  index_incidents_one_open_per_check            (check_id) UNIQUE WHERE (resolved_at IS NULL)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#  fk_rails_...  (alert_storm_id => alert_storms.id) ON DELETE => nullify
#  fk_rails_...  (check_id => checks.id) ON DELETE => cascade
#
class Incident < ApplicationRecord
  CAUSE_MESSAGE_LIMIT = 500

  belongs_to :account
  belongs_to :check
  # Set by Alerting::StormGuard (spec 020).
  belongs_to :alert_storm, optional: true
  has_many :events, class_name: "IncidentEvent", dependent: :delete_all
  has_many :alert_deliveries # rubocop:disable Rails/HasManyOrHasOneDependent -- the database cascades them
  has_many :status_page_notifications # rubocop:disable Rails/HasManyOrHasOneDependent -- the database cascades them

  # resolution_recovered?, resolution_paused?. The prefix keeps Incident.paused from reading like a check status.
  enum :resolution, { recovered: "recovered", paused: "paused", maintenance: "maintenance" }, prefix: true, validate: { allow_nil: true }

  validates :started_at, :cause_code, presence: true
  validates :resolution, presence: true, if: :resolved_at?
  validates :cause_message, length: { maximum: CAUSE_MESSAGE_LIMIT }

  scope :ongoing, -> { where(resolved_at: nil) }
  scope :resolved, -> { where.not(resolved_at: nil) }
  scope :recent_first, -> { order(started_at: :desc, id: :desc) }
  scope :overlapping, lambda { |range|
    where(started_at: ...range.end).where("incidents.resolved_at IS NULL OR incidents.resolved_at > ?", range.begin)
  }

  def ongoing?
    resolved_at.nil?
  end

  def duration_seconds(now: Time.current)
    ((resolved_at || now) - started_at).to_i.clamp(0..)
  end
end
