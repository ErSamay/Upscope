require "rails_helper"

RSpec.describe StatusPages::ScheduleSubscriberNotifications do
  include ActiveJob::TestHelper

  let(:account) { create(:account) }
  let(:check) { create(:check, account: account) }
  let(:incident) { create(:incident, check: check) }
  let!(:page) { create(:status_page, account: account, subscriber_delay_minutes: 10) }
  let!(:fast_page) { create(:status_page, account: account, subscriber_delay_minutes: 0) }

  before do
    create(:status_page_check, status_page: page, check: check)
    create(:status_page_check, status_page: fast_page, check: check)
    create(:status_page_check, status_page: create(:status_page, account: account, subscriptions_enabled: false), check: check)
    create(:status_page, account: account) # does not show the check
  end

  it "creates a down row per page that shows the check and takes subscribers, sent after each page's delay" do
    freeze_time do
      described_class.new(incident, :down).call

      expect(StatusPageNotification.down.pluck(:status_page_id)).to contain_exactly(page.id, fast_page.id)
      slow = StatusPageNotification.find_by!(status_page: page)
      expect(StatusPages::NotifySubscribersJob).to have_been_enqueued.with(slow.id).at(10.minutes.from_now)
      expect(StatusPages::NotifySubscribersJob).to have_been_enqueued.with(StatusPageNotification.find_by!(status_page: fast_page).id)
    end
  end

  it "does nothing twice" do
    2.times { described_class.new(incident, :down).call }

    expect(StatusPageNotification.count).to eq(2)
    expect(StatusPages::NotifySubscribersJob).to have_been_enqueued.twice
  end

  it "sends up only for pages whose down went out" do
    described_class.new(incident, :down).call
    StatusPageNotification.find_by!(status_page: page).update!(sent_at: Time.current)
    clear_enqueued_jobs

    described_class.new(incident, :up).call

    up = StatusPageNotification.up.sole
    expect(up.status_page).to eq(page)
    expect(StatusPages::NotifySubscribersJob).to have_been_enqueued.with(up.id)
  end
end
