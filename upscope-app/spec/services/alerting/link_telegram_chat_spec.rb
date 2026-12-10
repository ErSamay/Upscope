require "rails_helper"

RSpec.describe Alerting::LinkTelegramChat do
  let!(:channel) { create(:alert_channel, :telegram, config: {}, link_code: "abcDEF123", link_code_expires_at: 30.minutes.from_now) }

  def message(text, chat: { "id" => 555, "type" => "private", "first_name" => "Samay" })
    { "text" => text, "chat" => chat, "from" => { "first_name" => "Samay" } }
  end

  it "links a private chat with /start <code>, once" do
    expect(described_class.new(message("/start abcDEF123")).call).to eq("Connected to Upscope. Alerts for your monitors will arrive here.")
    expect(channel.reload).to have_attributes(chat_id: 555, link_code: nil, state: :active)
    expect(channel.config["chat_title"]).to eq("Samay")

    expect(described_class.new(message("/start abcDEF123")).call).to eq("This link has expired. Get a new one in Upscope.")
  end

  it "links a group with /start@bot <code>, titled by the group" do
    described_class.new(message("/start@UpscopeBot abcDEF123", chat: { "id" => -100_9, "type" => "group", "title" => "Ops" })).call

    expect(channel.reload.config).to eq("chat_id" => -100_9, "chat_title" => "Ops")
  end

  it "refuses an expired code and explains other messages" do
    channel.update!(link_code_expires_at: 1.minute.ago)

    expect(described_class.new(message("/start abcDEF123")).call).to eq("This link has expired. Get a new one in Upscope.")
    expect(described_class.new(message("hello")).call).to start_with("Open Upscope")
    expect(channel.reload.chat_id).to be_nil
  end
end
