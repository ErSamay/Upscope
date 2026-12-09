require "rails_helper"

RSpec.describe Monitoring::SendExpiryRemindersJob do
  let(:now) { Time.utc(2026, 12, 9, 9) }
  let(:membership) { create(:membership) }
  let(:channel) { create(:alert_channel, membership: membership) }

  around { |example| travel_to(now) { example.run } }

  def monitored(**attrs)
    create(:check, account: membership.account, target: "https://shop.example.com/", **attrs).tap do |check|
      create(:check_alert_channel, check: check, alert_channel: channel)
    end
  end

  it "sends exactly one email for a certificate 10 days from expiry" do
    check = monitored(ssl_expires_at: now + 10.days + 1.hour, ssl_issuer: "Let's Encrypt")

    perform_enqueued_jobs { described_class.perform_now }

    expect(check.expiry_reminders.order(:days_before).pluck(:days_before, :dispatched)).to eq([ [ 14, true ], [ 30, false ] ])
    expect(ActionMailer::Base.deliveries.size).to eq(1)
    expect(ActionMailer::Base.deliveries.sole.subject).to eq("[SSL] Certificate for shop.example.com expires in 10 days")
    expect(AlertDelivery.sole).to have_attributes(event: "ssl_expiry", status: "sent", incident_id: nil)
  end

  it "is safe to run twice the same day" do
    monitored(ssl_expires_at: now + 5.days)

    perform_enqueued_jobs { 2.times { described_class.perform_now } }

    expect(ActionMailer::Base.deliveries.size).to eq(1)
    expect(ExpiryReminder.count).to eq(3)
  end

  it "sends domain reminders and restarts after a renewal" do
    check = monitored(ssl_expiry_reminders: false, ssl_expires_at: now + 2.days, domain_name: "example.com",
                      domain_lookup_status: "ok", domain_expires_at: now + 29.days)

    perform_enqueued_jobs { described_class.perform_now }
    expect(ActionMailer::Base.deliveries.map(&:subject)).to eq([ "[Domain] example.com expires in 29 days" ])

    check.update_columns(domain_expires_at: now + 400.days)
    perform_enqueued_jobs { described_class.perform_now }
    expect(ActionMailer::Base.deliveries.size).to eq(1)
  end

  it "skips paused checks, http targets, unknown domains and channels without expiry alerts" do
    monitored(status: "paused", ssl_expires_at: now + 3.days)
    monitored(target: "http://plain.example.com/", ssl_expires_at: now + 3.days)
    monitored(domain_lookup_status: "unsupported_tld", domain_expires_at: now + 3.days)
    quiet = create(:alert_channel, membership: create(:membership, account: membership.account), notify_expiry: false)
    create(:check_alert_channel, check: monitored(ssl_expires_at: now + 3.days), alert_channel: quiet)
    channel.update!(notify_expiry: false)

    perform_enqueued_jobs { described_class.perform_now }

    expect(ActionMailer::Base.deliveries).to be_empty
    expect(ExpiryReminder.count).to eq(4)
  end
end
