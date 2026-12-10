# Public status pages (spec 021). Slugs are unique across all accounts: they are public URLs.
class CreateStatusPages < ActiveRecord::Migration[8.1]
  def change
    create_table :status_pages do |t|
      t.references :account, null: false, foreign_key: { on_delete: :cascade }
      t.string :name, null: false, limit: 100
      t.string :slug, null: false, limit: 50
      t.boolean :show_uptime, null: false, default: true
      t.boolean :show_incidents, null: false, default: true
      t.timestamps
    end
    add_index :status_pages, "lower(slug)", unique: true, name: "index_status_pages_on_lower_slug"
  end
end
