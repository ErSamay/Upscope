class CreateIncidentEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :incident_events do |t|
      t.references :incident, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.string :kind, null: false
      t.datetime :occurred_at, null: false
      t.jsonb :data, null: false, default: {}
      # No updated_at: events never change
      t.datetime :created_at, null: false

      t.index "incident_id, occurred_at DESC", name: "index_incident_events_on_incident_id_and_occurred_at"
    end
  end
end
