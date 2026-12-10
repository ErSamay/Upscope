require "rails_helper"

RSpec.describe Alerting::Channels::WebhookSender do
  let(:channel) { create(:alert_channel, :slack) }
  let(:url) { channel.webhook_url }
  let(:sender) { Alerting::Channels::SlackChannel.new(channel: channel, message: Alerting::MessageBuilder.test(channel)) }

  before { stub_dns("hooks.slack.com" => "52.1.2.3", "discord.com" => "162.159.1.1") }

  it "posts JSON and succeeds on 200" do
    stub = stub_request(:post, url).with(headers: { "Content-Type" => "application/json" }) { JSON.parse(it.body)["text"].present? }
                                   .to_return(status: 200, body: "ok")

    described_class.new(sender).call

    expect(stub).to have_been_requested
  end

  it "raises a retryable error with retry_in on 429" do
    stub_request(:post, url).to_return(status: 429, headers: { "Retry-After" => "7" }, body: "rate_limited")

    expect { described_class.new(sender).call }.to raise_error(Alerting::DeliveryError) { |error|
      expect(error).to have_attributes(retry_in: 7, permanent?: false, message: "Slack answered 429: rate_limited")
    }
  end

  it "reads Discord's retry_after from the body, rounded up" do
    discord = create(:alert_channel, :discord)
    stub_request(:post, discord.webhook_url).to_return(status: 429, body: { retry_after: 2.5 }.to_json)
    discord_sender = Alerting::Channels::DiscordChannel.new(channel: discord, message: Alerting::MessageBuilder.test(discord))

    expect { described_class.new(discord_sender).call }.to raise_error(Alerting::DeliveryError) { expect(it.retry_in).to eq(3) }
  end

  it "retries 5xx and timeouts, and not other 4xx" do
    stub_request(:post, url).to_return({ status: 503 }, { status: 400, body: "invalid_payload" })

    expect { described_class.new(sender).call }.to raise_error(Alerting::DeliveryError) { expect(it.permanent?).to be false }
    expect { described_class.new(sender).call }.to raise_error(Alerting::DeliveryError) { expect(it.permanent?).to be true }

    stub_request(:post, url).to_timeout
    expect { described_class.new(sender).call }.to raise_error(Alerting::DeliveryError) { expect(it.permanent?).to be false }
  end

  it "raises ChannelGone when the webhook no longer exists" do
    stub_request(:post, url).to_return(status: 404, body: "no_service")

    expect { described_class.new(sender).call }
      .to raise_error(Alerting::ChannelGone, "Slack says this webhook no longer exists (404)")
  end

  it "does not follow redirects, and fails for good on a private address" do
    stub_request(:post, url).to_return(status: 302, headers: { "Location" => "https://example.com/" })
    expect { described_class.new(sender).call }.to raise_error(Alerting::DeliveryError) { expect(it.permanent?).to be true }

    stub_dns("hooks.slack.com" => "10.0.0.5")
    expect { described_class.new(sender).call }.to raise_error(Alerting::DeliveryError) { expect(it.permanent?).to be true }
  end

  it "never puts the URL in an error" do
    stub_request(:post, url).to_return(status: 500, body: "")

    expect { described_class.new(sender).call }.to raise_error(Alerting::DeliveryError) { expect(it.message).not_to include("abcdef") }
  end
end
