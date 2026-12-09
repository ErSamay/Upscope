# Step 3: validate the foreign key added in the previous migration (strong_migrations).
class ValidateExpiryReminderForeignKeyOnAlertDeliveries < ActiveRecord::Migration[8.1]
  def change
    validate_foreign_key :alert_deliveries, :expiry_reminders
  end
end
