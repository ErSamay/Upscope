# Step 2 of 3: check existing rows without blocking writes.
class ValidateThreeSourceCheckOnAlertDeliveries < ActiveRecord::Migration[8.1]
  def change
    validate_check_constraint :alert_deliveries, name: "alert_deliveries_one_of_three_sources"
  end
end
