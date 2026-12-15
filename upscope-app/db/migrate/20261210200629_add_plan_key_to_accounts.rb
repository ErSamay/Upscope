class AddPlanKeyToAccounts < ActiveRecord::Migration[8.1]
  def change
    add_column :accounts, :plan_key, :string, null: false, default: "free"
  end
end
