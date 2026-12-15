# A period when a check was paused (spec 009). Paused time does not count for uptime (spec 000 section 8).
# Written only by Monitoring::PauseCheck and Monitoring::ResumeCheck.
# == Schema Information
#
# Table name: check_pauses
# Database name: primary
#
#  id         :bigint           not null, primary key
#  ended_at   :datetime
#  reason     :string           default("user"), not null
#  started_at :datetime         not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  check_id   :bigint           not null
#
# Indexes
#
#  index_check_pauses_on_check_id_and_started_at  (check_id,started_at)
#  index_check_pauses_one_open_per_check          (check_id) UNIQUE WHERE (ended_at IS NULL)
#
# Foreign Keys
#
#  fk_rails_...  (check_id => checks.id) ON DELETE => cascade
#
class CheckPause < ApplicationRecord
  belongs_to :check

  # Why the monitor was paused (spec 031): by a user, by a plan downgrade, or by a suspension (spec 036).
  enum :reason, { user: "user", plan_limit: "plan_limit", suspended: "suspended" }, validate: true

  validates :started_at, presence: true

  scope :open, -> { where(ended_at: nil) }
  scope :overlapping, lambda { |range|
    where(started_at: ...range.end).where("check_pauses.ended_at IS NULL OR check_pauses.ended_at > ?", range.begin)
  }
end
