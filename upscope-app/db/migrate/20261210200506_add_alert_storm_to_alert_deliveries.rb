# Storm alerts are deliveries too (spec 020). One per storm, channel and event.
# The unique index also serves lookups by storm, so the column needs no index of its own.
class AddAlertStormToAlertDeliveries < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_reference :alert_deliveries, :alert_storm, index: false
    add_index :alert_deliveries, %i[alert_storm_id alert_channel_id event], unique: true, where: "alert_storm_id IS NOT NULL",
                                                                             name: "index_alert_deliveries_storm_uniqueness",
                                                                             algorithm: :concurrently
  end
end
