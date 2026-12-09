# One check per heartbeat token (spec 014). Built without locking writes (strong_migrations).
class AddIndexOnChecksHeartbeatToken < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_index :checks, :heartbeat_token, unique: true, where: "heartbeat_token IS NOT NULL", algorithm: :concurrently
  end
end
