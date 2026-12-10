# Step 2 of 3 (spec 020): the foreign key, not yet checked against existing rows.
class AddAlertStormForeignKeyToIncidents < ActiveRecord::Migration[8.1]
  def change
    add_foreign_key :incidents, :alert_storms, on_delete: :nullify, validate: false
  end
end
