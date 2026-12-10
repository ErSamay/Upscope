# Monitor groups (spec 025): one group per monitor, like a folder.
class CreateCheckGroups < ActiveRecord::Migration[8.1]
  def change
    create_table :check_groups do |t|
      t.references :account, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.string :name, null: false, limit: 100
      t.integer :position, null: false, default: 0
      t.timestamps
    end
    add_index :check_groups, "account_id, lower(name)", unique: true, name: "index_check_groups_on_account_and_lower_name"
  end
end
