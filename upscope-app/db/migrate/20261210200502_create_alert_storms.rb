# A group of incidents that opened together (spec 020). At most one active storm per account.
class CreateAlertStorms < ActiveRecord::Migration[8.1]
  def change
    create_table :alert_storms do |t|
      t.references :account, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.datetime :started_at, null: false
      t.datetime :last_incident_at, null: false
      t.datetime :ended_at
      t.integer :incidents_count, null: false, default: 0
      t.timestamps
    end
    add_index :alert_storms, :account_id, unique: true, where: "ended_at IS NULL", name: "index_alert_storms_one_active"
    add_index :alert_storms, %i[account_id started_at]
  end
end
