# A delivery is about an incident or an expiry reminder (spec 015). Step 1: the column and its index,
# built without locking writes. The foreign key follows in the next two migrations (strong_migrations).
class AddExpiryReminderToAlertDeliveries < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_reference :alert_deliveries, :expiry_reminder, index: { algorithm: :concurrently }
  end
end
