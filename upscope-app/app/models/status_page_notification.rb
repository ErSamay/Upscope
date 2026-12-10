# One subscriber notification per status page, incident and event (spec 023). sent_at is nil while scheduled.
# A down row that never went out (the incident ended first) means no up row either.
# == Schema Information
#
# Table name: status_page_notifications
# Database name: primary
#
#  id               :bigint           not null, primary key
#  event            :string           not null
#  recipients_count :integer          default(0), not null
#  sent_at          :datetime
#  created_at       :datetime         not null
#  incident_id      :bigint           not null
#  status_page_id   :bigint           not null
#
# Indexes
#
#  index_status_page_notifications_on_incident_id  (incident_id)
#  index_status_page_notifications_unique          (status_page_id,incident_id,event) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (incident_id => incidents.id) ON DELETE => cascade
#  fk_rails_...  (status_page_id => status_pages.id) ON DELETE => cascade
#
class StatusPageNotification < ApplicationRecord
  belongs_to :status_page
  belongs_to :incident

  enum :event, { down: "down", up: "up" }, validate: true

  scope :unsent, -> { where(sent_at: nil) }

  def sent? = sent_at.present?
end
