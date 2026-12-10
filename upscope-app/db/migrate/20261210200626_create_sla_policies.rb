class CreateSlaPolicies < ActiveRecord::Migration[8.1]
  def change
    create_table :sla_policies do |t|
      t.references :account, null: false, foreign_key: { on_delete: :cascade }
      t.string :name, null: false, limit: 100
      t.decimal :target_percent, precision: 6, scale: 3, null: false
      t.decimal :warning_percent, precision: 6, scale: 3, null: false
      t.string :period, null: false, default: "monthly"
      t.boolean :covers_all, null: false, default: true
      # Change detection for the worse-verdict emails (spec 029).
      t.string :last_verdict
      t.date :last_verdict_period_start
      t.timestamps
    end
  end
end
