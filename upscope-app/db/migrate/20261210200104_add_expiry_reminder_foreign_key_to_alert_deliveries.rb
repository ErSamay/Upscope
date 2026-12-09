# Step 2: the foreign key without checking existing rows, so it does not block writes (strong_migrations).
class AddExpiryReminderForeignKeyToAlertDeliveries < ActiveRecord::Migration[8.1]
  def change
    add_foreign_key :alert_deliveries, :expiry_reminders, on_delete: :cascade, validate: false
  end
end
