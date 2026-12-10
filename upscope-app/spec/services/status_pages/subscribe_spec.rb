require "rails_helper"

RSpec.describe StatusPages::Subscribe do
  include ActiveJob::TestHelper

  let(:page) { create(:status_page) }

  def subscribe(email, now: Time.current) = described_class.new(page, email, now: now).call

  it "creates a pending subscriber and sends one confirmation" do
    expect { expect(subscribe(" New@Example.org ")).to eq(:check_inbox) }
      .to have_enqueued_mail(SubscriberMailer, :confirmation)

    expect(page.subscribers.sole).to have_attributes(email: "new@example.org", confirmed_at: nil)
  end

  it "sends at most one confirmation an hour for the same email" do
    expect { 5.times { subscribe("new@example.org") } }.to have_enqueued_mail(SubscriberMailer, :confirmation).once
    expect { subscribe("new@example.org", now: 61.minutes.from_now) }.to have_enqueued_mail(SubscriberMailer, :confirmation).once
  end

  it "says the same for a confirmed email and sends nothing" do
    create(:status_page_subscriber, :confirmed, status_page: page, email: "old@example.org", confirmation_sent_at: 1.week.ago)

    expect { expect(subscribe("old@example.org")).to eq(:check_inbox) }.not_to have_enqueued_mail
  end

  it "makes someone who unsubscribed confirm again" do
    subscriber = create(:status_page_subscriber, :unsubscribed, status_page: page, confirmation_sent_at: 1.week.ago)

    expect { subscribe(subscriber.email) }.to have_enqueued_mail(SubscriberMailer, :confirmation)
    expect(subscriber.reload).to have_attributes(unsubscribed_at: nil, confirmed_at: nil, state: :pending)
  end

  it "rejects a bad email" do
    expect { expect(subscribe("nope")).to eq(:invalid) }.not_to have_enqueued_mail
    expect(page.subscribers).to be_empty
  end
end
