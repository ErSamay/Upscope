require "rails_helper"

RSpec.describe Maintenance::Schedule do
  def window(**attrs)
    build(:maintenance_window, { kind: "daily", starts_on: Date.new(2026, 1, 1), start_time: "02:00", duration_minutes: 120,
                                 time_zone: "Asia/Kolkata" }.merge(attrs))
  end

  def ist(*args) = ActiveSupport::TimeZone["Asia/Kolkata"].local(*args)

  it "runs once on its day" do
    schedule = window(kind: "once", starts_on: Date.new(2026, 12, 13)).schedule

    expect(schedule.occurrence_at(ist(2026, 12, 13, 3))).to eq(ist(2026, 12, 13, 2)...ist(2026, 12, 13, 4))
    expect(schedule.occurrence_at(ist(2026, 12, 13, 4))).to be_nil
    expect(schedule.occurrence_at(ist(2026, 12, 14, 3))).to be_nil
    expect(schedule.next_occurrences(from: ist(2026, 12, 1), count: 3).size).to eq(1)
  end

  it "runs daily from the start date to the end date" do
    schedule = window(starts_on: Date.new(2026, 12, 10), ends_on: Date.new(2026, 12, 12)).schedule

    expect(schedule.occurrence_at(ist(2026, 12, 9, 3))).to be_nil
    expect(schedule.occurrence_at(ist(2026, 12, 12, 3))).to be_present
    expect(schedule.occurrence_at(ist(2026, 12, 13, 3))).to be_nil
    expect(schedule.next_occurrences(from: ist(2026, 12, 1), count: 10).map { it.begin.day }).to eq([ 10, 11, 12 ])
  end

  it "covers Monday 01:30 for a weekly Sunday 23:00 window of 3 hours" do
    schedule = window(kind: "weekly", weekdays: [ 0 ], start_time: "23:00", duration_minutes: 180).schedule

    expect(schedule.occurrence_at(ist(2026, 12, 14, 1, 30))).to eq(ist(2026, 12, 13, 23)...ist(2026, 12, 14, 2)) # Dec 13 is a Sunday
    expect(schedule.occurrence_at(ist(2026, 12, 15, 1, 30))).to be_nil
  end

  it "runs weekly on each chosen day" do
    schedule = window(kind: "weekly", weekdays: [ 1, 3 ]).schedule

    expect(schedule.next_occurrences(from: ist(2026, 12, 13), count: 3).map { it.begin.to_date })
      .to eq([ Date.new(2026, 12, 14), Date.new(2026, 12, 16), Date.new(2026, 12, 21) ])
  end

  it "runs monthly, on the last day when the month is shorter" do
    schedule = window(kind: "monthly", day_of_month: 31).schedule

    expect(schedule.next_occurrences(from: ist(2027, 1, 15), count: 3).map { it.begin.to_date })
      .to eq([ Date.new(2027, 1, 31), Date.new(2027, 2, 28), Date.new(2027, 3, 31) ])
    expect(schedule.occurrence_at(ist(2028, 2, 29, 3))).to be_present # leap year
  end

  it "starts after a spring-forward gap and takes the first of an ambiguous fall-back time" do
    zone = ActiveSupport::TimeZone["America/New_York"]
    spring = window(time_zone: "America/New_York", start_time: "02:30", duration_minutes: 60).schedule
    # 2026-03-08 02:00 EST jumps to 03:00 EDT: 02:30 does not exist.
    start = spring.next_occurrences(from: zone.local(2026, 3, 8, 0), count: 1).first.begin
    expect(start).to eq(Time.utc(2026, 3, 8, 7, 30)) # 03:30 EDT
    expect(spring.occurrence_at(Time.utc(2026, 3, 8, 8))).to be_present

    fall = window(time_zone: "America/New_York", start_time: "01:30", duration_minutes: 30).schedule
    # 2026-11-01 01:30 happens twice; the first is EDT.
    expect(fall.next_occurrences(from: zone.local(2026, 11, 1, 0), count: 1).first.begin).to eq(Time.utc(2026, 11, 1, 5, 30))
  end

  it "lists the running occurrence first, and stops at starting_before" do
    schedule = window.schedule

    list = schedule.next_occurrences(from: ist(2026, 12, 13, 3), count: 5, starting_before: ist(2026, 12, 15))
    expect(list.map(&:begin)).to eq([ ist(2026, 12, 13, 2), ist(2026, 12, 14, 2) ])
  end
end
