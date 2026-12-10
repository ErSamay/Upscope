class CreateSlaPolicyGroups < ActiveRecord::Migration[8.1]
  def change
    create_table :sla_policy_groups do |t|
      t.references :sla_policy, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :check_group, null: false, foreign_key: { on_delete: :cascade }
      t.timestamps
    end
    add_index :sla_policy_groups, %i[sla_policy_id check_group_id], unique: true
  end
end
