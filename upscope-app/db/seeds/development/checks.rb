# Three demo monitors on the demo user's account (spec 005), alerting the demo user's email channel
# (spec 007). Loaded from db/seeds.rb in development. Creates only what is missing.
demo_user = User.find_by(email: ENV.fetch("DEMO_USER_EMAIL"))
membership = demo_user&.memberships&.first

if membership
  Alerting::EnsureEmailChannel.new(membership).call

  %w[https://example.com https://httpbin.org/status/503 https://www.google.com].each do |url|
    next if membership.account.checks.exists?(target: url)

    Monitoring::CreateCheck.new(account: membership.account, user: demo_user,
                                params: { target: url, interval_seconds: 60, timeout_seconds: 30 }).call
  end
end
