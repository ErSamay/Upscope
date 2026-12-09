class CreateIncidents < ActiveRecord::Migration[8.1]
  def change
    create_table :incidents do |t|
      t.references :account, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :check, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.datetime :started_at, null: false
      t.datetime :resolved_at
      t.string :resolution
      t.string :cause_code, null: false
      t.string :cause_message
      t.integer :status_code
      t.jsonb :details, null: false, default: {}
      t.timestamps

      # The database makes two open incidents for one check impossible
      t.index :check_id, unique: true, where: "resolved_at IS NULL", name: "index_incidents_one_open_per_check"
      # These two lead with the foreign keys, so they also serve them
      t.index "account_id, started_at DESC", name: "index_incidents_on_account_id_and_started_at"
      t.index "check_id, started_at DESC", name: "index_incidents_on_check_id_and_started_at"
      t.check_constraint "resolved_at IS NULL OR resolved_at >= started_at", name: "incidents_resolved_after_started"
    end
  end
end
