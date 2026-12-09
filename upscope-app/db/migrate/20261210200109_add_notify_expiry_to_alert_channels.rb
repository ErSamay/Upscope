# Channels choose whether they get SSL and domain expiry reminders (spec 015). On by default.
class AddNotifyExpiryToAlertChannels < ActiveRecord::Migration[8.1]
  def change
    add_column :alert_channels, :notify_expiry, :boolean, null: false, default: true
  end
end
