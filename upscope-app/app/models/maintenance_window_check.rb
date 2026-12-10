# One monitor covered by a maintenance window that does not apply to all (spec 024).
# == Schema Information
#
# Table name: maintenance_window_checks
# Database name: primary
#
#  id                    :bigint           not null, primary key
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  check_id              :bigint           not null
#  maintenance_window_id :bigint           not null
#
# Indexes
#
#  idx_on_maintenance_window_id_check_id_ac834d4f64  (maintenance_window_id,check_id) UNIQUE
#  index_maintenance_window_checks_on_check_id       (check_id)
#
# Foreign Keys
#
#  fk_rails_...  (check_id => checks.id) ON DELETE => cascade
#  fk_rails_...  (maintenance_window_id => maintenance_windows.id) ON DELETE => cascade
#
class MaintenanceWindowCheck < ApplicationRecord
  belongs_to :maintenance_window
  belongs_to :check
end
