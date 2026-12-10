require "rails_helper"

RSpec.describe Monitoring::UptimeCalculator do
  let(:now) { Time.utc(2026, 12, 9, 12) }
  let(:check) { create(:check, created_at: now - 30.days) }
  let(:calc) { described_class.new(check, now: now) }

  around { |example| travel_to(now) { example.run } }

  def incident(started, resolved)
    create(:incident, check: check, started_at: started, resolved_at: resolved, resolution: resolved && "recovered")
  end

  it "is 100 without incidents" do
    expect(calc.percent((now - 1.day)...now)).to eq(100.0)
    expect(calc.downtime_seconds((now - 1.day)...now)).to eq(0)
  end

  it "subtracts a resolved incident" do
    incident(now - 2.hours, now - 2.hours + 864)

    expect(calc.percent((now - 1.day)...now)).to be_within(1e-9).of(99.0)
    expect(calc.downtime_seconds((now - 1.day)...now)).to eq(864)
  end

  it "counts an ongoing incident until now" do
    incident(now - 6.hours, nil)

    expect(calc.percent((now - 1.day)...now)).to be_within(1e-9).of(75.0)
  end

  it "counts only the part of an incident inside the range" do
    incident(now - 25.hours, now - 23.hours)

    expect(calc.downtime_seconds((now - 1.day)...now)).to eq(3600)
  end

  it "counts overlapping incidents once" do
    incident(now - 3.hours, now - 1.hour)
    create(:incident, :resolved, check: check, started_at: now - 2.hours, resolved_at: now - 30.minutes)

    expect(calc.downtime_seconds((now - 1.day)...now)).to eq(9000)
  end

  it "clips to the check's creation" do
    young = create(:check, created_at: now - 2.hours)
    create(:incident, check: young, started_at: now - 1.hour, resolved_at: now - 30.minutes, resolution: "recovered")
    calc = described_class.new(young, now: now)

    expect(calc.percents([ (now - 1.day)...now, (now - 365.days)...now ])).to all(be_within(1e-9).of(75.0))
  end

  it "clips to now" do
    expect(calc.percent((now - 1.hour)...(now + 1.hour))).to eq(100.0)
  end

  it "returns nil when nothing of the range was monitored" do
    expect(calc.percent((now - 60.days)...(now - 31.days))).to be_nil
    expect(calc.percent((now + 1.hour)...(now + 2.hours))).to be_nil
    expect(calc.downtime_seconds((now - 60.days)...(now - 31.days))).to eq(0)
  end

  it "loads incidents and pauses once for many ranges" do
    incident(now - 3.days, now - 2.days)
    ranges = [ 1.day, 7.days, 30.days, 365.days ].map { |length| (now - length)...now }

    queries = count_queries { calc.percents(ranges) }
    later = count_queries { ranges.each { |range| calc.downtime_seconds(range) && calc.incidents_count(range) } }

    expect(queries).to eq(2)
    expect(later).to eq(0)
  end

  it "counts incidents that overlap a range" do
    incident(now - 3.days, now - 2.days)
    incident(now - 2.hours, nil)

    expect(calc.incidents_count((now - 1.day)...now)).to eq(1)
    expect(calc.incidents_count((now - 7.days)...now)).to eq(2)
  end

  describe "paused time" do
    def pause(started, ended)
      create(:check_pause, check: check, started_at: started, ended_at: ended)
    end

    it "is not monitored time" do
      pause(now - 6.hours, now - 4.hours)
      incident(now - 1.hour, now - 30.minutes)

      expect(calc.percent((now - 1.day)...now)).to be_within(1e-9).of((79_200 - 1800) / 79_200.0 * 100)
    end

    it "counts an incident inside a pause once and not as downtime" do
      pause(now - 6.hours, now - 4.hours)
      incident(now - 5.hours, now - 3.hours)

      expect(calc.downtime_seconds((now - 1.day)...now)).to eq(3600)
      expect(calc.percent((now - 1.day)...now)).to be_within(1e-9).of((79_200 - 3600) / 79_200.0 * 100)
    end

    it "leaves maintenance out too, with pauses in the same query (spec 024)" do
      pause(now - 6.hours, now - 4.hours)
      create(:check_maintenance, check: check, started_at: now - 3.hours, ended_at: now - 2.hours)
      incident(now - 150.minutes, now - 90.minutes) # half inside the maintenance

      expect(calc.percent((now - 1.day)...now)).to be_within(1e-9).of((75_600 - 1800) / 75_600.0 * 100)
      expect(count_queries { described_class.new(check, now: now).percent((now - 1.day)...now) }).to eq(2)
    end

    it "gives nil when paused for the whole range, an open pause ending now" do
      pause(now - 2.days, nil)

      expect(calc.percent((now - 1.day)...now)).to be_nil
    end
  end

    def count_queries(&block)
    count = 0
    counter = ->(*, payload) { count += 1 unless payload[:name] == "SCHEMA" || payload[:sql].start_with?("SAVEPOINT", "RELEASE") }
    ActiveSupport::Notifications.subscribed(counter, "sql.active_record", &block)
    count
  end
end
