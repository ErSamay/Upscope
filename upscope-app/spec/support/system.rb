RSpec.configure do |config|
  config.before(:each, type: :system) { driven_by :cuprite }
end
