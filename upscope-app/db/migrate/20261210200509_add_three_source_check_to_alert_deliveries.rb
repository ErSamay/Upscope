# Step 1 of 3 of replacing the spec 015 check (spec 020): exactly one of incident, expiry reminder or storm.
class AddThreeSourceCheckToAlertDeliveries < ActiveRecord::Migration[8.1]
  def change
    add_check_constraint :alert_deliveries,
                         "num_nonnulls(incident_id, expiry_reminder_id, alert_storm_id) = 1",
                         name: "alert_deliveries_one_of_three_sources", validate: false
  end
end
