require "rails_helper"

RSpec.describe Dashboard::Overview do
  let(:now) { Time.utc(2026, 12, 9, 12) }
  let(:account) { create(:account) }
  let(:overview) { described_class.new(account, now: now) }

  around { |example| travel_to(now) { example.run } }

  it "is empty without monitors" do
    expect(overview).to be_empty
    expect(overview.last_24_hours.uptime).to be_nil
  end

  it "counts statuses, with verifying as down" do
    create(:check, account: account, status: "up")
    create(:check, account: account, status: "down", status_changed_at: now - 1.hour)
    create(:check, account: account, status: "verifying", status_changed_at: now - 1.minute)
    create(:check, account: account, status: "paused")

    expect(overview).not_to be_empty
    expect(overview.status_counts.values_at("up", "paused", "pending")).to eq([ 1, 1, 0 ])
    expect(overview.down_total).to eq(2)
    expect(overview).not_to be_no_active_checks
  end

  it "lists the longest outages first and counts the rest" do
    checks = Array.new(12) { |i| create(:check, account: account, status: "down", status_changed_at: now - (i + 1).hours) }
    create(:incident, check: checks.last)

    expect(overview.down_checks.size).to eq(10)
    expect(overview.down_checks.first).to eq(checks.last)
    expect(overview.down_checks.first.open_incident).to be_present
    expect(overview.down_more_count).to eq(2)
  end

  it "weights uptime by monitored time, not a plain average of percents" do
    old = create(:check, account: account, created_at: now - 10.days)
    young = create(:check, account: account, created_at: now - 1.hour)
    create(:incident, :resolved, check: young, started_at: now - 30.minutes, resolved_at: now - 15.minutes)
    create(:incident, :resolved, check: old, started_at: now - 3.hours, resolved_at: now - 2.hours)

    stats = overview.last_24_hours

    # old: 86400 monitored, 3600 down. young: 3600 monitored, 900 down.
    expect(stats.uptime).to be_within(1e-9).of((90_000 - 4500) / 90_000.0 * 100)
    expect(stats.uptime).not_to be_within(0.1).of((95.833 + 75.0) / 2)
    expect(stats).to have_attributes(incidents_count: 2, affected_count: 2, downtime_seconds: 4500)
  end

  it "leaves out a monitor paused for the whole window" do
    active = create(:check, account: account, created_at: now - 2.days)
    paused = create(:check, account: account, created_at: now - 2.days, status: "paused")
    create(:check_pause, check: paused, started_at: now - 2.days)
    create(:incident, :resolved, check: active, started_at: now - 2.hours, resolved_at: now - 1.hour)

    expect(overview.last_24_hours.uptime).to be_within(1e-9).of((86_400 - 3600) / 86_400.0 * 100)
  end

  it "says no active monitors when all are paused" do
    paused = create(:check, account: account, status: "paused", created_at: now - 2.days)
    create(:check_pause, check: paused, started_at: now - 2.days)

    expect(overview).to be_no_active_checks
    expect(overview.last_24_hours.uptime).to be_nil
  end

  it "has the 5 newest incidents of the account" do
    check = create(:check, account: account)
    incidents = Array.new(6) { |i| create(:incident, :resolved, check: check, started_at: now - (i + 2).hours, resolved_at: now - (i + 1).hours) }
    create(:incident, check: create(:check))

    expect(overview.latest_incidents).to eq(incidents.first(5))
  end
end
