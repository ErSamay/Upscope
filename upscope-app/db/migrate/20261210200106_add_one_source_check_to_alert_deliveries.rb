# incident_id becomes optional, and exactly one of incident_id and expiry_reminder_id must be set (spec 015).
# The check constraint is added without checking existing rows; the next migration validates it (strong_migrations).
class AddOneSourceCheckToAlertDeliveries < ActiveRecord::Migration[8.1]
  def change
    change_column_null :alert_deliveries, :incident_id, true
    add_check_constraint :alert_deliveries, "(incident_id IS NULL) <> (expiry_reminder_id IS NULL)",
                         name: "alert_deliveries_one_source", validate: false
  end
end
