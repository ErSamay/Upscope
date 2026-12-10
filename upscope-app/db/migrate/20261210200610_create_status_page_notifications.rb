# One row per status page, incident and event (spec 023): makes sending idempotent and "up only after down" checkable.
class CreateStatusPageNotifications < ActiveRecord::Migration[8.1]
  def change
    create_table :status_page_notifications do |t|
      t.references :status_page, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :incident, null: false, foreign_key: { on_delete: :cascade }
      t.string :event, null: false
      t.datetime :sent_at
      t.integer :recipients_count, null: false, default: 0
      t.datetime :created_at, null: false
    end
    add_index :status_page_notifications, %i[status_page_id incident_id event], unique: true, name: "index_status_page_notifications_unique"
  end
end
