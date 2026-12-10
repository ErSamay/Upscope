# Email subscribers of a status page, double opt-in (spec 023). Rows are kept after unsubscribing to honor the opt-out.
class CreateStatusPageSubscribers < ActiveRecord::Migration[8.1]
  def change
    create_table :status_page_subscribers do |t|
      t.references :status_page, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.string :email, null: false, limit: 254
      t.string :token, null: false, limit: 32
      t.datetime :confirmation_sent_at
      t.datetime :confirmed_at
      t.datetime :unsubscribed_at
      t.timestamps
    end
    add_index :status_page_subscribers, %i[status_page_id email], unique: true
    add_index :status_page_subscribers, :token, unique: true
  end
end
