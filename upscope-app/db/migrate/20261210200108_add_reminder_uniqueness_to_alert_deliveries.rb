# One delivery per reminder and channel (spec 015). Built without locking writes.
class AddReminderUniquenessToAlertDeliveries < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_index :alert_deliveries, %i[expiry_reminder_id alert_channel_id], unique: true,
              where: "expiry_reminder_id IS NOT NULL", name: "index_alert_deliveries_reminder_uniqueness",
              algorithm: :concurrently
  end
end
