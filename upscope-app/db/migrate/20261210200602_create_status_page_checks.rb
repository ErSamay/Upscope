# The monitors on a status page, in order, with an optional public name (spec 021).
class CreateStatusPageChecks < ActiveRecord::Migration[8.1]
  def change
    create_table :status_page_checks do |t|
      t.references :status_page, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :check, null: false, foreign_key: { on_delete: :cascade }
      t.string :display_name, limit: 100
      t.integer :position, null: false, default: 0
      t.timestamps
    end
    add_index :status_page_checks, %i[status_page_id check_id], unique: true
    add_index :status_page_checks, %i[status_page_id position]
  end
end
