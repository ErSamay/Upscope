# Results rolled up per check and UTC hour. Written by Monitoring::RecordStats.
# == Schema Information
#
# Table name: check_stats_hourly
# Database name: primary
#
#  id                   :bigint           not null, primary key
#  bucket_start         :datetime         not null
#  checks_count         :integer          default(0), not null
#  failures_count       :integer          default(0), not null
#  response_time_max_ms :integer
#  response_time_min_ms :integer
#  response_time_sum_ms :bigint           default(0), not null
#  responses_count      :integer          default(0), not null
#  check_id             :bigint           not null
#
# Indexes
#
#  index_check_stats_hourly_on_check_id_and_bucket_start  (check_id,bucket_start) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (check_id => checks.id) ON DELETE => cascade
#
class CheckStatHourly < ApplicationRecord
  self.table_name = "check_stats_hourly"

  belongs_to :check
end
