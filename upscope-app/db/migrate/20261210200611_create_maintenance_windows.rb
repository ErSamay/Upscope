# Planned maintenance (spec 024): once, daily, weekly or monthly, in the window's own time zone.
class CreateMaintenanceWindows < ActiveRecord::Migration[8.1]
  def change
    create_table :maintenance_windows do |t|
      t.references :account, null: false, foreign_key: { on_delete: :cascade }
      t.string :name, null: false, limit: 100
      t.string :kind, null: false
      t.date :starts_on, null: false
      t.time :start_time, null: false
      t.integer :duration_minutes, null: false
      t.integer :weekdays, array: true, null: false, default: []
      t.integer :day_of_month
      t.date :ends_on
      t.string :time_zone, null: false
      t.boolean :applies_to_all, null: false, default: false
      t.boolean :enabled, null: false, default: true
      t.timestamps
    end
  end
end
