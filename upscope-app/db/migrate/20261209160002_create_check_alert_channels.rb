class CreateCheckAlertChannels < ActiveRecord::Migration[8.1]
  def change
    create_table :check_alert_channels do |t|
      t.references :check, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :alert_channel, null: false, foreign_key: { on_delete: :cascade }
      t.datetime :created_at, null: false

      # Leads with check_id, so it also serves that foreign key
      t.index %i[check_id alert_channel_id], unique: true
    end
  end
end
