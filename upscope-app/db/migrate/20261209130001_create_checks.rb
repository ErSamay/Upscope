class CreateChecks < ActiveRecord::Migration[8.1]
  def change
    create_table :checks do |t|
      t.references :account, null: false, foreign_key: true, index: false
      t.string :name, null: false
      t.string :kind, null: false, default: "http"
      t.string :target, null: false
      t.integer :interval_seconds, null: false, default: 300
      t.integer :timeout_seconds, null: false, default: 30
      t.string :status, null: false, default: "pending"
      t.jsonb :settings, null: false, default: {}

      # Scheduling and state, written by the engine (spec 005)
      t.datetime :next_check_at
      t.datetime :last_checked_at
      t.datetime :status_changed_at
      t.integer :consecutive_failures, null: false, default: 0
      t.datetime :first_failure_at
      t.integer :last_response_time_ms

      t.timestamps

      # (account_id, lower(name)) also serves lookups by account_id
      t.index "account_id, lower((name)::text)", name: "index_checks_on_account_id_and_name"
      t.index :next_check_at, name: "index_checks_on_next_check_at_active",
                              where: "status NOT IN ('paused', 'maintenance')"
      t.index %i[account_id status], name: "index_checks_on_account_id_and_status"
    end
  end
end
