# SSL certificate and domain expiry per check (spec 015). Nullable columns, and two booleans with a default,
# which PostgreSQL 11 and newer add without a table rewrite. One add_column each, so strong_migrations checks every one.
class AddExpiryColumnsToChecks < ActiveRecord::Migration[8.1]
  def change
    add_column :checks, :ssl_expires_at, :datetime
    add_column :checks, :ssl_issuer, :string
    add_column :checks, :ssl_subject, :string
    add_column :checks, :ssl_checked_at, :datetime
    add_column :checks, :domain_name, :string
    add_column :checks, :domain_expires_at, :datetime
    add_column :checks, :domain_checked_at, :datetime
    add_column :checks, :domain_lookup_status, :string
    add_column :checks, :domain_lookup_error, :string
    add_column :checks, :ssl_expiry_reminders, :boolean, null: false, default: true
    add_column :checks, :domain_expiry_reminders, :boolean, null: false, default: true
  end
end
