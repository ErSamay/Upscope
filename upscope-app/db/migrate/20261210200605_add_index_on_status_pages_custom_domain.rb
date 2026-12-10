# One page per custom domain, case insensitive (spec 022). Built without locking writes.
class AddIndexOnStatusPagesCustomDomain < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_index :status_pages, "lower(custom_domain)", unique: true, where: "custom_domain IS NOT NULL",
                                                     name: "index_status_pages_on_lower_custom_domain", algorithm: :concurrently
  end
end
