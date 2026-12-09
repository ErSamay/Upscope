# Validates alert_deliveries_one_source, added in the previous migration (strong_migrations).
class ValidateOneSourceCheckOnAlertDeliveries < ActiveRecord::Migration[8.1]
  def change
    validate_check_constraint :alert_deliveries, name: "alert_deliveries_one_source"
  end
end
