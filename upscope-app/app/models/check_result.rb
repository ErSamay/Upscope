# One run of a check. Partitioned by month. Written only by Monitoring::ApplyResult.
# No foreign key to checks (spec 005): orphans are never read and leave with their partition.
# == Schema Information
#
# Table name: check_results
# Database name: primary
#
#  id               :bigint           not null, primary key
#  checked_at       :datetime         not null, primary key
#  details          :jsonb            not null
#  error_code       :string
#  error_message    :string
#  passed           :boolean          not null
#  response_time_ms :integer
#  status_code      :integer
#  check_id         :bigint           not null
#
# Indexes
#
#  index_check_results_on_check_id_and_checked_at  (check_id,checked_at DESC)
#
class CheckResult < ApplicationRecord
  belongs_to :check

  scope :recent, -> { order(checked_at: :desc) }
end
