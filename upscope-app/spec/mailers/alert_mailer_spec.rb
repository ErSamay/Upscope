require "rails_helper"

RSpec.describe AlertMailer do
  let(:user) { create(:user, email: "ops@example.com", timezone: "Asia/Kolkata") }
  let(:membership) { create(:membership, user: user) }
  let(:check) { create(:check, account: membership.account, name: "Shop <script>", target: "https://shop.example.com/") }
  let(:incident) do
    create(:incident, check: check, started_at: Time.utc(2026, 12, 9, 10, 0), cause_code: "unexpected_status",
                      status_code: 503, cause_message: "HTTP 503")
  end
  let(:channel) { create(:alert_channel, membership: membership) }

  def delivery(event)
    create(:alert_delivery, incident: incident, alert_channel: channel, event: event)
  end

  it "sends the down email" do
    mail = described_class.down(delivery("down"))

    expect(mail.subject).to eq("[Down] Shop <script> is down")
    expect(mail.to).to eq([ "ops@example.com" ])
    expect(mail.header["X-Upscope-Incident"].value).to eq(incident.id.to_s)
    html = mail.html_part.body.to_s
    expect(html).to include("Shop &lt;script&gt;", "HTTP 503", "Dec 9, 2026 15:30 IST", "http://example.com/incidents/#{incident.id}")
    expect(html).not_to include("<script>")
    expect(mail.text_part.body.to_s).to include("Shop <script>", "Dec 9, 2026 15:30 IST", "/incidents/#{incident.id}")
  end

  it "sends the up email with the downtime" do
    incident.update!(resolved_at: Time.utc(2026, 12, 9, 12, 13), resolution: "recovered")
    mail = described_class.up(delivery("up"))

    expect(mail.subject).to eq("[Up] Shop <script> is back up")
    expect(mail.html_part.body.to_s).to include("It was down for 2h 13m.", "Dec 9, 2026 17:43 IST")
    expect(mail.text_part.body.to_s).to include("It was down for 2h 13m.")
  end

  it "does not change the zone of the caller" do
    Time.use_zone("Etc/UTC") do
      described_class.down(delivery("down")).message

      expect(Time.zone.name).to eq("Etc/UTC")
    end
  end
end
