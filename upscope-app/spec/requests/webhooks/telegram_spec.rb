require "rails_helper"

RSpec.describe "Telegram webhook", type: :request do
  let(:headers) { { "X-Telegram-Bot-Api-Secret-Token" => "s3cret", "CONTENT_TYPE" => "application/json" } }

  before { stub_const("ENV", ENV.to_h.merge("TELEGRAM_WEBHOOK_SECRET" => "s3cret")) }

  it "requires the secret header" do
    post "/webhooks/telegram", params: {}.to_json, headers: headers.merge("X-Telegram-Bot-Api-Secret-Token" => "wrong")

    expect(response).to have_http_status(:unauthorized)
  end

  it "links a chat on /start and replies in the response" do
    channel = create(:alert_channel, :telegram, config: {}, link_code: "abc123", link_code_expires_at: 1.hour.from_now)
    update = { update_id: 1, message: { text: "/start abc123", chat: { id: 77, type: "private", first_name: "Samay" } } }

    post "/webhooks/telegram", params: update.to_json, headers: headers

    expect(response.parsed_body).to eq("method" => "sendMessage", "chat_id" => 77,
                                       "text" => "Connected to Upscope. Alerts for your monitors will arrive here.")
    expect(channel.reload.chat_id).to eq(77)
  end

  it "disables channels of a chat the bot left" do
    channel = create(:alert_channel, :telegram)
    update = { update_id: 2, my_chat_member: { chat: { id: -100_123 }, new_chat_member: { status: "kicked" } } }

    post "/webhooks/telegram", params: update.to_json, headers: headers

    expect(response).to have_http_status(:ok)
    expect(channel.reload).to have_attributes(state: :disabled, disabled_reason: "The bot was removed from this Telegram chat")
  end
end
