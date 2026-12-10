# One line of an incident's timeline (spec 006). Never changes after it is written.
# == Schema Information
#
# Table name: incident_events
# Database name: primary
#
#  id          :bigint           not null, primary key
#  data        :jsonb            not null
#  kind        :string           not null
#  occurred_at :datetime         not null
#  created_at  :datetime         not null
#  incident_id :bigint           not null
#
# Indexes
#
#  index_incident_events_on_incident_id_and_occurred_at  (incident_id,occurred_at DESC)
#
# Foreign Keys
#
#  fk_rails_...  (incident_id => incidents.id) ON DELETE => cascade
#
class IncidentEvent < ApplicationRecord
  belongs_to :incident

  enum :kind, { opened: "opened", resolved: "resolved", alert_sent: "alert_sent", alert_failed: "alert_failed",
                alert_delayed: "alert_delayed", alert_cancelled: "alert_cancelled", alert_suppressed: "alert_suppressed" },
       validate: true

  validates :occurred_at, presence: true

  scope :newest_first, -> { order(occurred_at: :desc, id: :desc) }
end
