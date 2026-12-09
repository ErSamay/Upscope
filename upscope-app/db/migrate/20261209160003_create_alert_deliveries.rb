class CreateAlertDeliveries < ActiveRecord::Migration[8.1]
  def change
    create_table :alert_deliveries do |t|
      t.references :account, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :incident, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :alert_channel, null: false, foreign_key: { on_delete: :cascade }
      t.string :event, null: false
      t.integer :sequence, null: false, default: 0
      t.string :status, null: false, default: "pending"
      t.integer :attempts, null: false, default: 0
      t.datetime :sent_at
      t.string :error_message
      t.timestamps

      # One alert per incident, channel, event and repeat. Leads with incident_id, so it serves that foreign key
      t.index %i[incident_id alert_channel_id event sequence], unique: true, name: "index_alert_deliveries_uniqueness"
      t.index "account_id, created_at DESC", name: "index_alert_deliveries_on_account_id_and_created_at"
    end
  end
end
