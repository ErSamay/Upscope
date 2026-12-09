class CreateAlertChannels < ActiveRecord::Migration[8.1]
  def change
    create_table :alert_channels do |t|
      t.references :account, null: false, foreign_key: { on_delete: :cascade }
      t.string :kind, null: false
      t.string :name, null: false
      t.references :membership, foreign_key: { on_delete: :cascade }, index: false
      t.jsonb :config, null: false, default: {}
      t.boolean :notify_down, null: false, default: true
      t.boolean :notify_up, null: false, default: true
      t.timestamps

      # Email channels always have a membership, so this index also serves the foreign key cascade for them
      t.index :membership_id, unique: true, where: "kind = 'email'", name: "index_alert_channels_one_email_per_membership"
    end
  end
end
