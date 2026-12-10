require "rails_helper"

RSpec.describe StatusPages::NotifySubscribersJob do
  include ActiveJob::TestHelper

  let(:account) { create(:account) }
  let(:page) { create(:status_page, account: account) }
  let(:api) { create(:check, account: account, name: "api.internal") }
  let(:incident) { create(:incident, check: api, started_at: 6.minutes.ago) }
  let!(:confirmed) { create(:status_page_subscriber, :confirmed, status_page: page, confirmed_at: 1.day.ago) }

  before do
    create(:status_page_check, status_page: page, check: api, display_name: "API")
    create(:status_page_subscriber, status_page: page) # pending
    create(:status_page_subscriber, :unsubscribed, status_page: page)
  end

  def notification(event = "down", for_incident: incident)
    create(:status_page_notification, status_page: page, incident: for_incident, event: event)
  end

  it "sends down to confirmed subscribers only, once" do
    row = notification

    expect { described_class.perform_now(row.id) }
      .to have_enqueued_mail(SubscriberMailer, :down).with(confirmed, row).exactly(:once)
    expect(row.reload).to have_attributes(recipients_count: 1)
    expect(row.sent_at).to be_present

    expect { described_class.perform_now(row.id) }.not_to have_enqueued_mail
  end

  it "sends nothing when the incident ended before the delay, and then no up either" do
    incident.update!(resolved_at: 1.minute.ago, resolution: "recovered")
    row = notification

    expect { described_class.perform_now(row.id) }.not_to have_enqueued_mail
    expect(row.reload.sent_at).to be_nil

    StatusPages::ScheduleSubscriberNotifications.new(incident, :up).call
    expect(StatusPageNotification.up).to be_empty
  end

  it "groups down rows of the same page that opened within a minute into one email" do
    db = create(:check, account: account)
    web = create(:check, account: account)
    create(:status_page_check, status_page: page, check: db, display_name: "Database")
    create(:status_page_check, status_page: page, check: web, display_name: "Website")
    rows = [ notification,
             notification(for_incident: create(:incident, check: db, started_at: incident.started_at + 20.seconds)),
             notification(for_incident: create(:incident, check: web, started_at: incident.started_at + 50.seconds)) ]
    later = notification(for_incident: create(:incident, check: create(:check, account: account), started_at: incident.started_at + 3.minutes))

    expect { described_class.perform_now(rows.first.id) }
      .to have_enqueued_mail(SubscriberMailer, :grouped_down).with(confirmed, rows.map(&:id)).exactly(:once)
    expect(rows.map { it.reload.sent_at }).to all(be_present)
    expect(later.reload.sent_at).to be_nil

    expect { rows.each { described_class.perform_now(it.id) } }.not_to have_enqueued_mail
  end

  it "sends up only to people who were confirmed when the down went out" do
    notification.update!(sent_at: 2.minutes.ago, recipients_count: 1)
    create(:status_page_subscriber, :confirmed, status_page: page, confirmed_at: 1.minute.ago)
    incident.update!(resolved_at: Time.current, resolution: "recovered")
    up = notification("up")

    expect { described_class.perform_now(up.id) }.to have_enqueued_mail(SubscriberMailer, :up).with(confirmed, up).exactly(:once)
  end

  it "queues mails in batches without loading all subscribers at once" do
    create_list(:status_page_subscriber, 3, :confirmed, status_page: page)
    stub_const("#{described_class}::BATCH_SIZE", 2)

    expect { described_class.perform_now(notification.id) }.to have_enqueued_mail(SubscriberMailer, :down).exactly(4).times
  end

  it "skips a monitor that left the page" do
    page.status_page_checks.delete_all

    expect { described_class.perform_now(notification.id) }.not_to have_enqueued_mail
  end
end
