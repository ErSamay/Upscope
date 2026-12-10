# Monitor tags (spec 025): many free labels per monitor. Names are stored lowercase.
class CreateTags < ActiveRecord::Migration[8.1]
  def change
    create_table :tags do |t|
      t.references :account, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.string :name, null: false, limit: 30
      t.string :color, null: false
      t.timestamps
    end
    add_index :tags, %i[account_id name], unique: true
  end
end
