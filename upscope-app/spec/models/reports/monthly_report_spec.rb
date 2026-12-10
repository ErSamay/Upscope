require "rails_helper"

RSpec.describe Reports::MonthlyReport do
  let(:account) { create(:account, timezone: "Asia/Kolkata", created_at: Time.zone.parse("2026-09-15")) }
  let(:now) { Time.zone.parse("2026-12-01 10:00") }
  let(:november) { Date.new(2026, 11, 1) }
  let(:zone) { ActiveSupport::TimeZone["Asia/Kolkata"] }

  def check(name, created_at: Time.zone.parse("2026-09-15"))
    create(:check, account: account, name: name, created_at: created_at)
  end

  def outage(check, from, minutes)
    create(:incident, :resolved, check: check, started_at: from, resolved_at: from + minutes.minutes)
  end

  it "uses the calendar month in the workspace timezone" do
    report = described_class.new(account, month: november, now: now)

    expect(report.range.begin).to eq(zone.local(2026, 11, 1))
    expect(report.range.end).to eq(zone.local(2026, 12, 1))
  end

  it "weights uptime by monitored time, counts incidents and downtime, and finds the longest incident" do
    api = check("api")
    web = check("web")
    outage(api, zone.local(2026, 11, 10, 12), 60)
    outage(api, zone.local(2026, 11, 20, 12), 30)
    # Starts in October: only the November part counts.
    outage(web, zone.local(2026, 10, 31, 23), 120)

    report = described_class.new(account, month: november, now: now)

    month_seconds = 30 * 86_400
    expect(report.incidents_count).to eq(3)
    expect(report.downtime_seconds).to eq((60 + 30 + 60) * 60)
    expect(report.overall_uptime).to be_within(0.0001).of((2 * month_seconds - 150 * 60) / (2.0 * month_seconds) * 100)
    expect(report.longest_incident).to have_attributes(check: api, duration_seconds: 3600)
    expect(report.rows.map { it.check.name }).to eq(%w[api web])
  end

  it "covers only the days a monitor existed, so a monitor added mid-month is not penalised" do
    late = check("late", created_at: zone.local(2026, 11, 20))
    outage(late, zone.local(2026, 11, 25), 60)

    row = described_class.new(account, month: november, now: now).rows.sole

    expect(row.uptime).to be_within(0.0001).of((11 * 86_400 - 3600) / (11 * 86_400.0) * 100)
  end

  it "compares with the month before, and hides the change without data" do
    api = check("api")
    outage(api, zone.local(2026, 10, 5), 60)

    expect(described_class.new(account, month: november, now: now).change).to be_within(0.001).of(3600.0 / (31 * 86_400) * 100)
    expect(described_class.new(account, month: Date.new(2026, 9, 1), now: now).change).to be_nil
  end

  it "sorts by uptime, then name, and leaves out monitors created after the month" do
    b = check("b")
    check("a")
    check("future", created_at: zone.local(2026, 12, 1, 1))
    outage(b, zone.local(2026, 11, 3), 10)

    expect(described_class.new(account, month: november, now: now).rows.map { it.check.name }).to eq(%w[b a])
  end

  it "uses a fixed number of queries" do
    check("a")
    few = count_queries { described_class.new(account, month: november, now: now).tap { |r| [ r.rows, r.change, r.longest_incident ] } }
    3.times { |n| outage(check("m#{n}"), zone.local(2026, 11, 2), 5) }

    many = count_queries { described_class.new(account, month: november, now: now).tap { |r| [ r.rows, r.change, r.longest_incident ] } }
    expect(many).to eq(few)
  end

  it "lists full past months since the workspace was created, newest first" do
    expect(described_class.months_for(account, now: now)).to eq([ Date.new(2026, 11, 1), Date.new(2026, 10, 1), Date.new(2026, 9, 1) ])
    expect(described_class.months_for(create(:account, created_at: now), now: now)).to eq([])
  end
end
