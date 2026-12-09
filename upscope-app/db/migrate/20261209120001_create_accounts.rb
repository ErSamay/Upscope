class CreateAccounts < ActiveRecord::Migration[8.1]
  def change
    create_table :accounts do |t|
      t.string :name, null: false
      t.string :timezone, null: false, default: "Etc/UTC"

      t.timestamps
    end
  end
end
