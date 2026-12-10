require "rails_helper"

RSpec.describe Alerting::Channels::WebhookChannel do
  let(:url) { "https://hooks.example.com/upscope" }
  let(:channel) do
    create(:alert_channel, :chat, kind: "webhook", name: "Hook", secret: { webhook_url: url, headers: [ { name: "Authorization", value: "Bearer t" } ] })
  end
  let(:incident) { create(:incident, check: create(:check, account: channel.account)) }
  let(:delivery) { create(:alert_delivery, incident: incident, alert_channel: channel, account: channel.account) }

  before { stub_dns("hooks.example.com" => "93.184.215.14") }

  it "signs the exact bytes it sends, with our headers and the user's" do
    stub_request(:post, url)
    travel_to(Time.utc(2026, 12, 9, 10)) { described_class.new(delivery).deliver! }

    expect(a_request(:post, url).with do |request|
      headers = request.headers
      Alerting::WebhookSignature.valid?(channel.signing_secret, headers["X-Upscope-Timestamp"], request.body, headers["X-Upscope-Signature"]) &&
        headers["X-Upscope-Timestamp"] == Time.utc(2026, 12, 9, 10).to_i.to_s &&
        headers["X-Upscope-Event"] == "monitor.down" && headers["X-Upscope-Delivery"] == Alerting::WebhookPayload.event_id(delivery.id) &&
        headers["User-Agent"] == "Upscope-Webhooks/1" && headers["Content-Type"] == "application/json" &&
        headers["Authorization"] == "Bearer t" && JSON.parse(request.body)["incident"]["id"] == incident.id
    end).to have_been_made
  end

  it "keeps the id and changes the signature on a retry" do
    stub_request(:post, url)
    travel_to(Time.utc(2026, 12, 9, 10)) { described_class.new(delivery).deliver! }
    travel_to(Time.utc(2026, 12, 9, 10, 1)) { described_class.new(delivery).deliver! }

    requests = WebMock::RequestRegistry.instance.requested_signatures.hash.keys
    expect(requests.map { it.headers["X-Upscope-Delivery"] }.uniq.size).to eq(1)
    expect(requests.map { it.headers["X-Upscope-Signature"] }.uniq.size).to eq(2)
  end

  it "maps statuses: 2xx ok, 410 gone, redirect and other 4xx permanent, 5xx retried" do
    sender = described_class.new(delivery)
    stub_request(:post, url).to_return({ status: 202 }, { status: 410 }, { status: 301, headers: { "Location" => "https://x.example.com/" } },
                                       { status: 422 }, { status: 503 })

    expect(sender.deliver!.status).to eq(202)
    expect { sender.deliver! }.to raise_error(Alerting::ChannelGone, "Endpoint asked to stop (410)")
    expect { sender.deliver! }.to raise_error(Alerting::DeliveryError, /Redirects are not followed. Use the final URL./) { expect(it.permanent?).to be true }
    expect { sender.deliver! }.to raise_error(Alerting::DeliveryError) { expect(it.permanent?).to be true }
    expect { sender.deliver! }.to raise_error(Alerting::DeliveryError) { expect(it.permanent?).to be false }
  end

  it "fails for good when the URL resolves to a private address" do
    stub_dns("hooks.example.com" => "10.0.0.8")

    expect { described_class.new(delivery).deliver! }.to raise_error(Alerting::DeliveryError) { expect(it.permanent?).to be true }
  end
end
