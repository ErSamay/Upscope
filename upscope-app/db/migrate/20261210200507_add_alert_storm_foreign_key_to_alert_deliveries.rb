# Cascade like the other sources: a delivery without a source would break the one source check.
class AddAlertStormForeignKeyToAlertDeliveries < ActiveRecord::Migration[8.1]
  def change
    add_foreign_key :alert_deliveries, :alert_storms, on_delete: :cascade, validate: false
  end
end
