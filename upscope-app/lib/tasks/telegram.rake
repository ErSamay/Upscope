# Points our Telegram bot at /webhooks/telegram (spec 017). Run once after deploy.
namespace :telegram do
  desc "Set the Telegram bot webhook to https://APP_HOST/webhooks/telegram"
  task set_webhook: :environment do
    abort "Set TELEGRAM_BOT_TOKEN, TELEGRAM_BOT_USERNAME and TELEGRAM_WEBHOOK_SECRET first." unless Alerting::Telegram.configured? && Alerting::Telegram.webhook_secret
    host = ENV.fetch("APP_HOST")
    body = { url: "https://#{host}/webhooks/telegram", secret_token: Alerting::Telegram.webhook_secret,
             allowed_updates: %w[message my_chat_member] }
    response = Monitoring::Http::Client.new(Alerting::Telegram.api_url("setWebhook"), timeout: 10, method: "POST",
                                                                                      headers: [ [ "Content-Type", "application/json" ] ], body: body.to_json).call
    # Never print the URL: it holds the bot token.
    puts "Telegram answered #{response.status}: #{response.body.to_s.truncate(300)}"
  end
end
