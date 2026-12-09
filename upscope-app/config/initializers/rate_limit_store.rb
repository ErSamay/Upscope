# Rails' rate_limit uses the cache store. The test env uses :null_store,
# which never counts, so tests get their own memory store.
RATE_LIMIT_STORE = Rails.env.test? ? ActiveSupport::Cache::MemoryStore.new : Rails.cache
