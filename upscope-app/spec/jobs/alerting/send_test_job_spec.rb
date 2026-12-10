require "rails_helper"

RSpec.describe Alerting::SendTestJob do
  let(:user) { create(:user, :with_account) }
  let(:channel) { create(:alert_channel, :slack, account: user.accounts.sole) }
  let(:cache) { ActiveSupport::Cache::MemoryStore.new }

  before do
    allow(Rails).to receive(:cache).and_return(cache)
    stub_dns("hooks.slack.com" => "52.1.2.3")
  end

  it "sends, re-enables the channel and tells the user" do
    channel.disable!("gone")
    stub = stub_request(:post, channel.webhook_url).with { JSON.parse(it.body)["text"] == "Test alert from Upscope" }.to_return(status: 200)

    allow(Turbo::StreamsChannel).to receive(:broadcast_append_to)

    described_class.perform_now(channel.id, user.id)

    expect(Turbo::StreamsChannel).to have_received(:broadcast_append_to)
      .with([ user, :notifications ], target: "notifications", html: a_string_including("Test message sent to Ops Slack."))

    expect(stub).to have_been_requested
    expect(channel.reload.state).to eq(:active)
    expect(cache.read(described_class.cache_key(channel.id, user.id))).to eq(ok: true, message: "Test message sent to Ops Slack.")
  end

  it "stores the provider error" do
    stub_request(:post, channel.webhook_url).to_return(status: 400, body: "invalid_token")

    described_class.perform_now(channel.id, user.id)

    expect(cache.read(described_class.cache_key(channel.id, user.id)))
      .to eq(ok: false, message: "Test message to Ops Slack failed: Slack answered 400: invalid_token")
  end

  it "sends a test email for an email channel" do
    email = Alerting::EnsureEmailChannel.new(user.memberships.sole).call

    expect { described_class.perform_now(email.id, user.id) }.to change(ActionMailer::Base.deliveries, :size).by(1)
    expect(ActionMailer::Base.deliveries.last.subject).to eq("[Test] Test alert from Upscope")
  end
end
