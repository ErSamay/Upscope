require "rails_helper"

RSpec.describe Alerting::Channels::TelegramChannel do
  let(:channel) { create(:alert_channel, :telegram) }
  let(:sender) { described_class.new(channel: channel, message: Alerting::MessageBuilder.test(channel)) }
  let(:api) { "https://api.telegram.org/bot123:abc/sendMessage" }

  before do
    stub_const("ENV", ENV.to_h.merge("TELEGRAM_BOT_TOKEN" => "123:abc", "TELEGRAM_BOT_USERNAME" => "UpscopeBot"))
    stub_dns("api.telegram.org" => "149.154.167.220")
  end

  it "sends HTML to the linked chat and needs ok: true" do
    stub = stub_request(:post, api).with { JSON.parse(it.body).values_at("chat_id", "parse_mode") == [ -100_123, "HTML" ] }
                                   .to_return(status: 200, body: { ok: true }.to_json)
    sender.deliver!
    expect(stub).to have_been_requested

    stub_request(:post, api).to_return(status: 200, body: { ok: false }.to_json)
    expect { sender.deliver! }.to raise_error(Alerting::DeliveryError)
  end

  it "is gone on 403 and uses Telegram's retry_after on 429" do
    stub_request(:post, api).to_return({ status: 403, body: { ok: false, description: "Forbidden: bot was kicked" }.to_json },
                                       { status: 429, body: { ok: false, parameters: { retry_after: 5 } }.to_json })

    expect { sender.deliver! }.to raise_error(Alerting::ChannelGone, "Telegram says this webhook no longer exists (403)")
    expect { sender.deliver! }.to raise_error(Alerting::DeliveryError) { expect(it.retry_in).to eq(5) }
  end

  it "is skipped without a bot token" do
    stub_const("ENV", ENV.to_h.except("TELEGRAM_BOT_TOKEN"))

    expect(sender.skip_reason).to eq("Telegram is not configured on this server")
  end

  it "labels the chat by its title" do
    expect(sender.recipient_label).to eq("Ops group")
  end
end
