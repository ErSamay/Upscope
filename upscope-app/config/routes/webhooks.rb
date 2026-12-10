# Heartbeat pings from cron jobs and incoming webhooks. No login.
# Heartbeat pings (spec 014): GET, POST and HEAD, because cron tools often can only send GET.
match "/hb/:token", to: "webhooks/heartbeats#create", via: %i[get post head], as: :heartbeat,
                    constraints: { token: /[A-Za-z0-9_-]{24,64}/ }

# Telegram bot updates (spec 017). Telegram sends a secret header we check.
post "/webhooks/telegram", to: "webhooks/telegram#create", as: :telegram_webhook
