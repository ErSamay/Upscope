# Which monitor has which tag (spec 025).
class CreateTaggings < ActiveRecord::Migration[8.1]
  def change
    create_table :taggings do |t|
      t.references :tag, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :check, null: false, foreign_key: { on_delete: :cascade }
      t.datetime :created_at, null: false
    end
    add_index :taggings, %i[tag_id check_id], unique: true
  end
end
