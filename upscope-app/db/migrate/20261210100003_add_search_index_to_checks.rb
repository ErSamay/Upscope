# checks is an existing table, so the index is built without locking writes (strong_migrations).
class AddSearchIndexToChecks < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_index :checks, "(lower(name) || ' ' || lower(target)) gin_trgm_ops", using: :gin,
              name: "index_checks_on_search", algorithm: :concurrently
  end
end
