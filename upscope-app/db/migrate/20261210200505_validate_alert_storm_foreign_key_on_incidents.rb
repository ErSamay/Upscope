# Step 3 of 3 (spec 020): check existing rows without blocking writes.
class ValidateAlertStormForeignKeyOnIncidents < ActiveRecord::Migration[8.1]
  def change
    validate_foreign_key :incidents, :alert_storms
  end
end
