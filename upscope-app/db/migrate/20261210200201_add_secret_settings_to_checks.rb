# Encrypted request secrets of HTTP and keyword checks: headers, body, basic auth (spec 016).
# Plain text column: Check stores JSON in it by hand, so Active Record encryption wraps one string.
class AddSecretSettingsToChecks < ActiveRecord::Migration[8.1]
  def change
    add_column :checks, :secret_settings, :text
  end
end
