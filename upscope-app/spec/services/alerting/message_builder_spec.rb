require "rails_helper"

RSpec.describe Alerting::MessageBuilder do
  let(:account) { create(:account, timezone: "Asia/Kolkata") }
  let(:check) { create(:check, account: account, name: "Shop", target: "https://shop.example.com") }
  let(:channel) { create(:alert_channel, :slack, account: account) }

  def delivery_for(incident, event)
    create(:alert_delivery, incident: incident, alert_channel: channel, account: account, event: event)
  end

  it "builds the down message in the account timezone" do
    incident = create(:incident, check: check, started_at: Time.utc(2026, 12, 9, 10), cause_message: "Timed out after 30 seconds")

    message = described_class.new(delivery_for(incident, "down")).call

    expect(message).to have_attributes(event: "down", title: "Down: Shop", text: "Timed out after 30 seconds", severity: :down,
                                       url: "http://example.com/incidents/#{incident.id}", link_label: "View incident")
    expect(message.fields).to eq([ [ "Monitor", "Shop" ], [ "Target", "https://shop.example.com" ], [ "Started", "Dec 9, 2026 15:30 IST" ] ])
  end

  it "uses the cause label when there is no message" do
    incident = create(:incident, check: check, cause_code: "unexpected_status", status_code: 503, cause_message: nil)

    expect(described_class.new(delivery_for(incident, "down")).call.text).to eq("HTTP 503")
  end

  it "builds the up message with the duration" do
    incident = create(:incident, check: check, started_at: Time.utc(2026, 12, 9, 10), resolved_at: Time.utc(2026, 12, 9, 11, 30),
                                 resolution: "recovered")

    message = described_class.new(delivery_for(incident, "up")).call

    expect(message).to have_attributes(title: "Up: Shop", text: "Back up after 1h 30m", severity: :up)
    expect(message.fields.last).to eq([ "Resolved", "Dec 9, 2026 17:00 IST" ])
  end

  it "builds expiry messages" do
    travel_to(Time.utc(2026, 12, 9, 9)) do
      check.update_columns(ssl_issuer: "Let's Encrypt")
      reminder = create(:expiry_reminder, check: check, kind: "ssl", expires_at: Time.utc(2026, 12, 19, 12))
      delivery = create(:alert_delivery, incident: nil, expiry_reminder: reminder, account: account, alert_channel: channel, event: "ssl_expiry")

      message = described_class.new(delivery).call

      expect(message).to have_attributes(title: "SSL certificate for shop.example.com expires in 10 days", severity: :warning,
                                         text: "Renew the certificate with your provider.", url: "http://example.com/monitors/#{check.id}")
      expect(message.fields).to include([ "Issuer", "Let's Encrypt" ], [ "Expires on", "Dec 19, 2026 17:30 IST" ])
    end
  end

  it "builds the test message" do
    expect(described_class.test(channel)).to have_attributes(event: "test", title: "Test alert from Upscope",
                                                             text: "This is a test alert from Upscope.", severity: :info,
                                                             url: "http://example.com/integrations", fields: [])
  end
  it "titles a reminder with how long it has been down (spec 019)" do
    travel_to(Time.utc(2026, 12, 9, 11, 30)) do
      incident = create(:incident, check: check, started_at: Time.utc(2026, 12, 9, 10))
      reminder = create(:alert_delivery, incident: incident, alert_channel: channel, account: account, event: "down", sequence: 3)

      message = described_class.new(reminder).call

      expect(message.title).to eq("Still down: Shop (for 1h 30m)")
      expect(message.fields.last).to eq([ "Down for", "1h 30m" ])
    end
  end
  describe "alert storms (spec 020)" do
    let(:storm) { create(:alert_storm, account: account) }

    def storm_delivery(event)
      create(:alert_delivery, incident: nil, alert_storm: storm, alert_channel: channel, account: account, event: event)
    end

    before do
      12.times do |n|
        create(:incident, check: create(:check, account: account, name: format("api-%02d", n)), alert_storm: storm,
                          cause_message: "Timed out after 30 seconds", **(n < 9 ? { resolved_at: Time.current, resolution: "recovered" } : {}))
      end
    end

    it "lists up to 10 monitors, then says how many more" do
      message = described_class.new(storm_delivery("storm_started")).call

      expect(message).to have_attributes(title: "Alert storm: 12 monitors went down in 5 minutes", severity: :down,
                                         url: "http://example.com/incidents?storm_id=#{storm.id}", link_label: "View incidents")
      lines = message.text.split("\n")
      expect(lines.size).to eq(11)
      expect(lines.first).to eq("api-00: Timed out after 30 seconds")
      expect(lines.last).to eq("and 2 more")
    end

    it "summarizes the end of the storm" do
      message = described_class.new(storm_delivery("storm_ended")).call

      expect(message).to have_attributes(title: "Alert storm ended", severity: :up)
      expect(message.text).to eq("12 monitors went down. 9 are back up. 3 are still down: api-09, api-10, api-11")
    end
  end
end
