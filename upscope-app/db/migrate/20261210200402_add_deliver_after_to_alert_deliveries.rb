# When a delayed down alert is due (spec 019).
class AddDeliverAfterToAlertDeliveries < ActiveRecord::Migration[8.1]
  def change
    add_column :alert_deliveries, :deliver_after, :datetime
  end
end
