# Per monitor and channel alert rules (spec 019): wait before the down alert, and repeat it while down.
# Constant defaults: safe on PostgreSQL 11+.
class AddRulesToCheckAlertChannels < ActiveRecord::Migration[8.1]
  def change
    add_column :check_alert_channels, :delay_minutes, :integer, null: false, default: 0
    add_column :check_alert_channels, :repeat_minutes, :integer, null: false, default: 0
  end
end
