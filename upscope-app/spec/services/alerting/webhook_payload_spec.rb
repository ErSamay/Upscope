require "rails_helper"

# Version 1 payloads (spec 018), compared with spec/fixtures/alerting/webhook_*.json. Stubbed records keep ids fixed.
RSpec.describe Alerting::WebhookPayload do
  let(:account) { build_stubbed(:account, id: 12, name: "Acme's workspace") }
  let(:check) do
    build_stubbed(:check, id: 345, account: account, name: "example.com", kind: "http", target: "https://example.com",
                          ssl_issuer: "Let's Encrypt", domain_name: "example.com")
  end
  let(:channel) { build_stubbed(:alert_channel, :chat, kind: "webhook", name: "Hook", account: account) }
  let(:at) { Time.utc(2026, 12, 7, 10, 15, 30) }

  def incident(**attrs)
    build_stubbed(:incident, id: 678, account: account, check: check, started_at: Time.utc(2026, 12, 7, 10, 14, 50),
                             cause_code: "timeout", cause_message: "No response in 30 s", status_code: nil, **attrs)
  end

  def reminder(id, kind, expires_at)
    build_stubbed(:expiry_reminder, id: id, check: check, account: account, kind: kind, expires_at: expires_at, days_before: 14)
  end

  def delivery(id, event, created_at: at, **source)
    build_stubbed(:alert_delivery, id: id, account: account, alert_channel: channel, event: event, created_at: created_at,
                                   incident: nil, **source)
  end

  def fixture(name) = JSON.parse(Rails.root.join("spec/fixtures/alerting/webhook_#{name}.json").read)

  def payload(delivery) = JSON.parse(described_class.new(delivery).call.to_json)

  it "builds monitor.down" do
    expect(payload(delivery(1001, "down", incident: incident))).to eq(fixture("down"))
  end

  it "builds monitor.up" do
    resolved = incident(resolved_at: Time.utc(2026, 12, 7, 10, 20, 50), resolution: "recovered")

    expect(payload(delivery(1002, "up", incident: resolved, created_at: Time.utc(2026, 12, 7, 10, 21)))).to eq(fixture("up"))
  end

  it "builds ssl.expiring and domain.expiring" do
    expect(payload(delivery(1003, "ssl_expiry", expiry_reminder: reminder(5, "ssl", Time.utc(2026, 12, 21, 12))))).to eq(fixture("ssl"))
    expect(payload(delivery(1004, "domain_expiry", expiry_reminder: reminder(6, "domain", Time.utc(2027, 1, 6, 12))))).to eq(fixture("domain"))
  end

  it "builds test without a monitor" do
    test = described_class.test(channel, now: at)

    expect(test).to include(type: "test", version: 1, created_at: "2026-12-07T10:15:30Z", monitor: nil, account: { id: 12, name: "Acme's workspace" })
    expect(test[:id]).to match(/\Aevt_test_[A-Za-z0-9]{16}\z/)
  end

  it "has fixed-width, stable event ids" do
    expect(described_class.event_id(1)).to eq("evt_0000000000001")
    expect(described_class.event_id(1001)).to eq("evt_00000000000Z9")
    expect(described_class.event_id(2**63 - 1).length).to eq(17)
  end
  it "numbers reminders in monitor.down only (spec 019)" do
    expect(payload(delivery(1001, "down", incident: incident).tap { it.sequence = 3 })["reminder"]).to eq(3)
    expect(payload(delivery(1002, "up", incident: incident(resolved_at: Time.utc(2026, 12, 7, 10, 20, 50), resolution: "recovered")))).not_to have_key("reminder")
  end
  describe "storm events (spec 020)" do
    let(:account) { create(:account) }
    let(:storm) { create(:alert_storm, account: account, started_at: Time.utc(2026, 12, 7, 10), ended_at: Time.utc(2026, 12, 7, 11)) }
    let(:channel) { create(:alert_channel, :slack, account: account) }

    it "builds storm.started and storm.ended with the storm's monitors" do
      down = create(:incident, check: create(:check, account: account, name: "api"), alert_storm: storm)
      create(:incident, :resolved, check: create(:check, account: account, name: "db"), alert_storm: storm)

      %w[storm_started storm_ended].each do |event|
        row = create(:alert_delivery, incident: nil, alert_storm: storm, alert_channel: channel, account: account, event: event)
        body = payload(row)

        expect(body).to include("type" => "storm.#{event.delete_prefix("storm_")}", "monitor" => nil)
        expect(body["storm"]).to include("id" => storm.id, "started_at" => "2026-12-07T10:00:00Z", "ended_at" => "2026-12-07T11:00:00Z",
                                         "incidents_count" => 2, "url" => "http://example.com/incidents?storm_id=#{storm.id}")
        expect(body["storm"]["monitors"]).to eq([ { "id" => down.check_id, "name" => "api", "status" => "down" },
                                                  { "id" => storm.incidents.where.not(id: down.id).sole.check_id, "name" => "db", "status" => "up" } ])
      end
    end
  end
end
