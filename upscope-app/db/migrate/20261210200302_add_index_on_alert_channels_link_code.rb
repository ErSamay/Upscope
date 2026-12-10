# Telegram link codes are looked up from the bot webhook and must be unique (spec 017).
class AddIndexOnAlertChannelsLinkCode < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_index :alert_channels, :link_code, unique: true, where: "link_code IS NOT NULL", algorithm: :concurrently
  end
end
