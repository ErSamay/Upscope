# Search must still find a check without a target (heartbeat, spec 014): `x || NULL` is NULL in PostgreSQL,
# so the search expression now uses coalesce, with its own index. The old index_checks_on_search is no longer
# used; dropping it is left to the user (AGENTS.md: no drop operations by agents).
class AddNullSafeSearchIndexToChecks < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_index :checks, "(lower(name) || ' ' || lower(coalesce(target, ''))) gin_trgm_ops", using: :gin,
              name: "index_checks_on_search_null_safe", algorithm: :concurrently
  end
end
