# Rails 8 loads routes lazily in test, and Devise configures Warden when routes load. Without this, the very first
# request of a run, when it is a login, finds Warden half configured and fails (found in spec 027).
RSpec.configure do |config|
  config.before(:suite) { Rails.application.reload_routes! }
end
