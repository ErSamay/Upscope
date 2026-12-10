# A period one check spent in maintenance (spec 024), like CheckPause. Left out of uptime.
# The window can be deleted later; the period stays, with no window.
# == Schema Information
#
# Table name: check_maintenances
# Database name: primary
#
#  id                    :bigint           not null, primary key
#  ended_at              :datetime
#  started_at            :datetime         not null
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  check_id              :bigint           not null
#  maintenance_window_id :bigint
#
# Indexes
#
#  index_check_maintenances_on_check_id_and_started_at  (check_id,started_at)
#  index_check_maintenances_on_maintenance_window_id    (maintenance_window_id)
#  index_check_maintenances_one_open                    (check_id) UNIQUE WHERE (ended_at IS NULL)
#
# Foreign Keys
#
#  fk_rails_...  (check_id => checks.id) ON DELETE => cascade
#  fk_rails_...  (maintenance_window_id => maintenance_windows.id) ON DELETE => nullify
#
class CheckMaintenance < ApplicationRecord
  belongs_to :check
  belongs_to :maintenance_window, optional: true

  validates :started_at, presence: true

  scope :open, -> { where(ended_at: nil) }
  scope :overlapping, lambda { |range|
    where(started_at: ...range.end).where("check_maintenances.ended_at IS NULL OR check_maintenances.ended_at > ?", range.begin)
  }
end
