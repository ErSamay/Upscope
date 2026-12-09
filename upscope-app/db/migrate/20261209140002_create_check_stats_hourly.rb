class CreateCheckStatsHourly < ActiveRecord::Migration[8.1]
  def change
    create_table :check_stats_hourly do |t|
      t.references :check, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.datetime :bucket_start, null: false
      t.integer :checks_count, null: false, default: 0
      t.integer :failures_count, null: false, default: 0
      t.integer :responses_count, null: false, default: 0
      t.bigint :response_time_sum_ms, null: false, default: 0
      t.integer :response_time_min_ms
      t.integer :response_time_max_ms

      # Leads with check_id, so it also serves the foreign key
      t.index %i[check_id bucket_start], unique: true, name: "index_check_stats_hourly_on_check_id_and_bucket_start"
    end
  end
end
