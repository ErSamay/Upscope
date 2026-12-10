# Step 3 of 3: the spec 015 check would reject storm deliveries. Reversible: the condition is given.
class RemoveTwoSourceCheckFromAlertDeliveries < ActiveRecord::Migration[8.1]
  def change
    remove_check_constraint :alert_deliveries, "(incident_id IS NULL) <> (expiry_reminder_id IS NULL)",
                            name: "alert_deliveries_one_source"
  end
end
