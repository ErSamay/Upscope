# Heartbeat checks get a secret token for their ping URL (spec 014). Nullable: other kinds have none.
class AddHeartbeatTokenToChecks < ActiveRecord::Migration[8.1]
  def change
    add_column :checks, :heartbeat_token, :string
  end
end
