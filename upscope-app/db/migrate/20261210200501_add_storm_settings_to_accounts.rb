# Alert storm protection settings (spec 020). Constant defaults: safe on PostgreSQL 11+.
class AddStormSettingsToAccounts < ActiveRecord::Migration[8.1]
  def change
    add_column :accounts, :storm_protection_enabled, :boolean, null: false, default: false
    add_column :accounts, :storm_threshold_type, :string, null: false, default: "count"
    add_column :accounts, :storm_threshold_value, :integer, null: false, default: 5
    add_column :accounts, :storm_window_seconds, :integer, null: false, default: 300
  end
end
