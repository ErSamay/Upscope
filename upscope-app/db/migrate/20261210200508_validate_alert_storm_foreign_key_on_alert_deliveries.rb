class ValidateAlertStormForeignKeyOnAlertDeliveries < ActiveRecord::Migration[8.1]
  def change
    validate_foreign_key :alert_deliveries, :alert_storms
  end
end
