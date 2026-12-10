require "rails_helper"

# == Schema Information
#
# Table name: status_page_subscribers
# Database name: primary
#
#  id                   :bigint           not null, primary key
#  confirmation_sent_at :datetime
#  confirmed_at         :datetime
#  email                :string(254)      not null
#  token                :string(32)       not null
#  unsubscribed_at      :datetime
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  status_page_id       :bigint           not null
#
# Indexes
#
#  index_status_page_subscribers_on_status_page_id_and_email  (status_page_id,email) UNIQUE
#  index_status_page_subscribers_on_token                     (token) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (status_page_id => status_pages.id) ON DELETE => cascade
#
RSpec.describe StatusPageSubscriber do
  let(:page) { create(:status_page) }

  it "normalizes the email and keeps one row per page and email" do
    subscriber = create(:status_page_subscriber, status_page: page, email: "  Reader@Example.ORG ")

    expect(subscriber.email).to eq("reader@example.org")
    expect(subscriber.token.length).to eq(32)
    expect(build(:status_page_subscriber, status_page: page, email: "READER@example.org")).not_to be_valid
    expect(build(:status_page_subscriber, email: "reader@example.org")).to be_valid
    expect(build(:status_page_subscriber, email: "not an email")).not_to be_valid
    expect(build(:status_page_subscriber, email: "#{"a" * 250}@x.io")).not_to be_valid
  end

  it "has confirmed, pending and unsubscribed scopes and states" do
    confirmed = create(:status_page_subscriber, :confirmed, status_page: page)
    pending = create(:status_page_subscriber, status_page: page)
    gone = create(:status_page_subscriber, :unsubscribed, status_page: page)

    expect(described_class.confirmed).to eq([ confirmed ])
    expect(described_class.pending).to eq([ pending ])
    expect(described_class.unsubscribed).to eq([ gone ])
    expect([ confirmed, pending, gone ].map(&:state)).to eq(%i[confirmed pending unsubscribed])
  end

  it "confirms and unsubscribes once, keeping the first time" do
    subscriber = create(:status_page_subscriber, status_page: page)
    subscriber.confirm!(Time.utc(2026, 1, 1))
    subscriber.confirm!(Time.utc(2026, 2, 1))
    expect(subscriber.reload.confirmed_at).to eq(Time.utc(2026, 1, 1))

    subscriber.unsubscribe!(Time.utc(2026, 3, 1))
    subscriber.unsubscribe!(Time.utc(2026, 4, 1))
    expect(subscriber.reload).to have_attributes(unsubscribed_at: Time.utc(2026, 3, 1), confirmed?: false)
  end

  it "expires confirmation links 48 hours after sending" do
    subscriber = build(:status_page_subscriber, confirmation_sent_at: 47.hours.ago)
    expect(subscriber.confirmation_expired?).to be(false)
    subscriber.confirmation_sent_at = 49.hours.ago
    expect(subscriber.confirmation_expired?).to be(true)
  end

  it "goes away with its page" do
    create(:status_page_subscriber, status_page: page)
    create(:status_page_notification, status_page: page)

    expect { page.destroy! }.to change(described_class, :count).by(-1).and change(StatusPageNotification, :count).by(-1)
  end

  it "accepts only the delay choices on the page" do
    expect(build(:status_page, subscriber_delay_minutes: 7)).not_to be_valid
    expect(build(:status_page, subscriber_delay_minutes: 0)).to be_valid
  end
end
