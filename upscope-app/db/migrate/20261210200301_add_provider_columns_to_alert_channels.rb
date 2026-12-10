# Chat channels (spec 017): encrypted webhook URL, auto-disable state and the Telegram link code.
class AddProviderColumnsToAlertChannels < ActiveRecord::Migration[8.1]
  def change
    add_column :alert_channels, :secret_config, :text
    add_column :alert_channels, :disabled_at, :datetime
    add_column :alert_channels, :disabled_reason, :string, limit: 255
    add_column :alert_channels, :link_code, :string
    add_column :alert_channels, :link_code_expires_at, :datetime
  end
end
