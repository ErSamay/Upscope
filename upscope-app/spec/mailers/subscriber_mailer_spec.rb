require "rails_helper"

RSpec.describe SubscriberMailer do
  let(:account) { create(:account, timezone: "Asia/Kolkata") }
  let(:page) { create(:status_page, account: account, name: "Acme", slug: "acme") }
  let(:check) { create(:check, account: account, name: "secret-db", target: "https://secret-db.acme-hidden.example.com/health") }
  let(:incident) { create(:incident, check: check, started_at: Time.utc(2026, 12, 9, 10), cause_message: "Connection refused by upstream") }
  let(:subscriber) { create(:status_page_subscriber, :confirmed, status_page: page, email: "reader@example.org") }

  before { create(:status_page_check, status_page: page, check: check, display_name: "Database") }

  def notification(event) = create(:status_page_notification, status_page: page, incident: incident, event: event)

  def bodies(mail) = [ mail.html_part.body.decoded, mail.text_part.body.decoded ]

  it "asks to confirm, without unsubscribe headers" do
    mail = described_class.confirmation(subscriber)

    expect(mail.subject).to eq("Confirm your subscription to Acme status")
    expect(mail.to).to eq([ "reader@example.org" ])
    expect(bodies(mail)).to all(include("http://example.com/subscriptions/#{subscriber.token}/confirmation"))
    expect(mail["List-Unsubscribe"]).to be_nil
  end

  it "says the service is down with the display name only, in the account's timezone, and can unsubscribe in one click" do
    mail = described_class.down(subscriber, notification("down"))

    expect(mail.subject).to eq("Database is down · Acme status")
    expect(bodies(mail)).to all(include("Database").and(include("Dec 9, 2026 15:30 IST")).and(include("http://example.com/status/acme")))
    expect(bodies(mail).join).not_to include("secret-db", "acme-hidden", "refused")
    expect(mail["List-Unsubscribe"].value).to eq("<http://example.com/subscriptions/#{subscriber.token}/unsubscribe>")
    expect(mail["List-Unsubscribe-Post"].value).to eq("List-Unsubscribe=One-Click")
  end

  it "says it is back up" do
    incident.update!(resolved_at: incident.started_at + 10.minutes, resolution: "recovered")

    mail = described_class.up(subscriber, notification("up"))

    expect(mail.subject).to eq("Database is back up · Acme status")
    expect(bodies(mail)).to all(include("15:40 IST"))
  end

  it "lists several services in one email" do
    web = create(:check, account: account)
    create(:status_page_check, status_page: page, check: web, display_name: "Website")
    other = create(:status_page_notification, status_page: page, incident: create(:incident, check: web), event: "down")

    mail = described_class.grouped_down(subscriber, [ notification("down").id, other.id ])

    expect(mail.subject).to eq("2 services are down · Acme status")
    expect(bodies(mail)).to all(include("Database").and(include("Website")))
  end

  it "links to the verified custom domain" do
    page.update!(custom_domain: "status.acme.com")
    page.update_columns(domain_status: "verified")

    expect(described_class.down(subscriber, notification("down")).text_part.body.decoded).to include("https://status.acme.com/")
  end

  it "sends nothing to someone who left after the mail was queued" do
    subscriber.unsubscribe!

    expect(described_class.down(subscriber, notification("down")).message).to be_a(ActionMailer::Base::NullMail)
  end
end
