# One row per expiry threshold reached for a check (spec 015). dispatched is false for thresholds skipped
# because a smaller one was due at the same time. The unique index makes the daily job safe to repeat.
class CreateExpiryReminders < ActiveRecord::Migration[8.1]
  def change
    create_table :expiry_reminders do |t|
      t.references :account, null: false, foreign_key: { on_delete: :cascade }
      t.references :check, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.string :kind, null: false
      t.datetime :expires_at, null: false
      t.integer :days_before, null: false
      t.boolean :dispatched, null: false
      t.datetime :created_at, null: false
    end
    add_index :expiry_reminders, %i[check_id kind expires_at days_before], unique: true,
              name: "index_expiry_reminders_uniqueness"
  end
end
