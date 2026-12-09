# Each request and system spec starts with empty rate limit counters (spec 002).
RSpec.configure do |config|
  config.before(:each, type: :request) { RATE_LIMIT_STORE.clear }
  config.before(:each, type: :system) { RATE_LIMIT_STORE.clear }
end
