# Heartbeat checks have no target (spec 014). Check validates target presence for URL and host kinds only.
class ChangeChecksTargetNull < ActiveRecord::Migration[8.1]
  def change
    change_column_null :checks, :target, true
  end
end
