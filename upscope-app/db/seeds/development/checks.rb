# Three demo monitors on the demo user's account (spec 005). Loaded from db/seeds.rb in development.
# Creates only what is missing.
demo_user = User.find_by(email: ENV.fetch("DEMO_USER_EMAIL"))
account = demo_user&.accounts&.first

if account
  %w[https://example.com https://httpbin.org/status/503 https://www.google.com].each do |url|
    next if account.checks.exists?(target: url)

    Monitoring::CreateCheck.new(account: account, params: { target: url, interval_seconds: 60, timeout_seconds: 30 }).call
  end
end
