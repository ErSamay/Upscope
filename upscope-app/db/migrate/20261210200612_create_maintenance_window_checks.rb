# The monitors a maintenance window covers when it does not apply to all (spec 024).
class CreateMaintenanceWindowChecks < ActiveRecord::Migration[8.1]
  def change
    create_table :maintenance_window_checks do |t|
      t.references :maintenance_window, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :check, null: false, foreign_key: { on_delete: :cascade }
      t.timestamps
    end
    add_index :maintenance_window_checks, %i[maintenance_window_id check_id], unique: true
  end
end
