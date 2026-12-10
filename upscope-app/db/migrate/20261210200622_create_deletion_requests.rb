class CreateDeletionRequests < ActiveRecord::Migration[8.1]
  def change
    create_table :deletion_requests do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      # Set for a workspace deletion, empty for a user deletion (spec 027).
      t.references :account, foreign_key: { on_delete: :cascade }
      t.string :token_digest, null: false
      t.datetime :expires_at, null: false
      t.datetime :confirmed_at
      t.timestamps
    end
    add_index :deletion_requests, :token_digest, unique: true
  end
end
