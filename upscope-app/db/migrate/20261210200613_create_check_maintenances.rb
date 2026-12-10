# Periods a check actually spent in maintenance (spec 024), like check_pauses: left out of uptime, kept as history.
class CreateCheckMaintenances < ActiveRecord::Migration[8.1]
  def change
    create_table :check_maintenances do |t|
      t.references :check, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :maintenance_window, foreign_key: { on_delete: :nullify }
      t.datetime :started_at, null: false
      t.datetime :ended_at
      t.timestamps
    end
    add_index :check_maintenances, %i[check_id started_at]
    add_index :check_maintenances, :check_id, unique: true, where: "ended_at IS NULL", name: "index_check_maintenances_one_open"
  end
end
