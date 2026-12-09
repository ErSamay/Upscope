class CreateCheckPauses < ActiveRecord::Migration[8.1]
  def change
    create_table :check_pauses do |t|
      t.references :check, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.datetime :started_at, null: false
      t.datetime :ended_at
      t.timestamps

      # The database makes two open pauses for one check impossible
      t.index :check_id, unique: true, where: "ended_at IS NULL", name: "index_check_pauses_one_open_per_check"
      # Leads with check_id, so it also serves the foreign key
      t.index %i[check_id started_at]
      t.check_constraint "ended_at IS NULL OR ended_at >= started_at", name: "check_pauses_ended_after_started"
    end
  end
end
