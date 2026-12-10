# Step 1 of 3 (spec 020): the column and its index, built without locking writes.
class AddAlertStormToIncidents < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_reference :incidents, :alert_storm, index: { algorithm: :concurrently }
  end
end
