class CreateReportDeliveries < ActiveRecord::Migration[8.1]
  def change
    create_table :report_deliveries do |t|
      t.references :account, null: false, foreign_key: { on_delete: :cascade }, index: false
      # First day of the reported month.
      t.date :month, null: false
      t.datetime :sent_at
      t.integer :recipients_count, null: false, default: 0
      t.timestamps
    end
    # One send per workspace and month (spec 028).
    add_index :report_deliveries, %i[account_id month], unique: true
  end
end
