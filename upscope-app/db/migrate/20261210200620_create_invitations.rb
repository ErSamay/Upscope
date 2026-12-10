class CreateInvitations < ActiveRecord::Migration[8.1]
  def change
    create_table :invitations do |t|
      t.references :account, null: false, foreign_key: { on_delete: :cascade }
      t.references :invited_by, foreign_key: { to_table: :users, on_delete: :nullify }
      t.string :email, null: false, limit: 254
      t.string :role, null: false
      t.string :token_digest, null: false
      t.datetime :expires_at, null: false
      t.datetime :accepted_at
      t.datetime :revoked_at
      t.timestamps
    end
    add_index :invitations, :token_digest, unique: true
    # One open invitation per email in a workspace (spec 026).
    add_index :invitations, %i[account_id email], unique: true, where: "accepted_at IS NULL AND revoked_at IS NULL",
                                                   name: "index_invitations_one_open_per_email"
  end
end
