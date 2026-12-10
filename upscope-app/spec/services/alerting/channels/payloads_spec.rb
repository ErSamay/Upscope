require "rails_helper"

# Exact payload per provider (spec 017), compared with spec/fixtures/alerting/<kind>_down.json.
RSpec.describe "Chat channel payloads" do # rubocop:disable RSpec/DescribeClass
  let(:message) do
    Alerting::Message.new(event: "down", title: "Down: Shop <prod> & co", text: "Timed out after 30 seconds", severity: :down,
                          url: "https://app.upscope.test/incidents/42",
                          fields: [ [ "Monitor", "Shop <prod> & co" ], [ "Target", "https://shop.example.com" ], [ "Started", "Dec 9, 2026 15:30 IST" ] ])
  end
  let(:channel) { build(:alert_channel, :telegram, config: { "chat_id" => -100_123 }) }

  around { |example| travel_to(Time.utc(2026, 12, 9, 10)) { example.run } }

  {
    "slack" => Alerting::Channels::SlackChannel, "discord" => Alerting::Channels::DiscordChannel,
    "teams" => Alerting::Channels::TeamsChannel, "google_chat" => Alerting::Channels::GoogleChatChannel,
    "telegram" => Alerting::Channels::TelegramChannel
  }.each do |kind, klass|
    it "#{kind} matches its fixture" do
      expected = JSON.parse(Rails.root.join("spec/fixtures/alerting/#{kind}_down.json").read)

      expect(JSON.parse(klass.new(channel: channel, message: message).payload.to_json)).to eq(expected)
    end
  end

  it "truncates long text for Discord and Telegram, and keeps Telegram tags whole" do
    long = message.with(text: "x" * 5000)

    expect(Alerting::Channels::DiscordChannel.new(channel: channel, message: long).payload[:embeds][0][:description].length).to eq(4096)
    text = Alerting::Channels::TelegramChannel.new(channel: channel, message: long.with(text: "&" * 5000)).payload[:text]
    expect(text.length).to be <= 4096
    expect(text).to end_with(%(<a href="https://app.upscope.test/incidents/42">View incident</a>))
    expect(text).to match(/&amp;…\n/)
  end

  it "turns off Discord mentions and colors by severity" do
    payload = Alerting::Channels::DiscordChannel.new(channel: channel, message: message.with(severity: :up)).payload

    expect(payload[:allowed_mentions]).to eq(parse: [])
    expect(payload[:embeds][0][:color]).to eq(0x22C55E)
  end
end
