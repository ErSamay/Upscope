# Branding, layout, password, indexing and custom domain of a status page (spec 022).
# Constant defaults: safe on PostgreSQL 11+.
class AddBrandingToStatusPages < ActiveRecord::Migration[8.1]
  def change
    add_column :status_pages, :accent_color, :string, null: false, default: "#5b5bf0", limit: 7
    add_column :status_pages, :theme, :string, null: false, default: "system"
    add_column :status_pages, :homepage_url, :string, limit: 2048
    add_column :status_pages, :footer_text, :string, limit: 200
    add_column :status_pages, :show_branding, :boolean, null: false, default: true
    add_column :status_pages, :density, :string, null: false, default: "wide"
    add_column :status_pages, :alignment, :string, null: false, default: "left"
    add_column :status_pages, :search_indexing, :boolean, null: false, default: true
    add_column :status_pages, :password_enabled, :boolean, null: false, default: false
    add_column :status_pages, :password_digest, :string
    add_column :status_pages, :custom_domain, :string, limit: 253
    add_column :status_pages, :domain_status, :string, null: false, default: "none"
    add_column :status_pages, :domain_checked_at, :datetime
    add_column :status_pages, :domain_verified_at, :datetime
    add_column :status_pages, :domain_pending_since, :datetime
  end
end
