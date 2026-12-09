require "rails_helper"

RSpec.describe Checks::DailyUptimeQuery do
  it "returns 30 local days, oldest first, today until now" do
    now = Time.utc(2026, 12, 9, 6) # 11:30 in Kolkata
    Time.use_zone("Asia/Kolkata") do
      travel_to(now) do
        check = create(:check, created_at: now - 40.days)
        create(:incident, check: check, started_at: now - 1.hour, resolved_at: now - 30.minutes, resolution: "recovered")

        days = described_class.new.call(check)

        expect(days.size).to eq(30)
        expect(days.first[:date]).to eq(Date.new(2026, 11, 10))
        expect(days.last[:date]).to eq(Date.new(2026, 12, 9))
        expect(days.last[:downtime_seconds]).to eq(1800)
        expect(days.last[:uptime]).to be_within(1e-9).of((41_400 - 1800) / 41_400.0 * 100)
        expect(days.first[:uptime]).to eq(100.0)
      end
    end
  end

  it "has no data before the check existed" do
    now = Time.utc(2026, 12, 9, 12)
    travel_to(now) do
      check = create(:check, created_at: now - 10.seconds)

      days = described_class.new.call(check)

      expect(days[0..28].pluck(:uptime)).to all(be_nil)
      expect(days.last[:uptime]).to eq(100.0)
    end
  end

  it "handles a 23 hour daylight saving day" do
    now = Time.utc(2027, 3, 15, 12)
    Time.use_zone("America/New_York") do
      travel_to(now) do
        check = create(:check, created_at: now - 60.days)
        # Clocks went forward on Mar 14, 2027: that local day has 23 hours
        create(:incident, check: check, started_at: Time.zone.local(2027, 3, 14, 10), resolved_at: Time.zone.local(2027, 3, 14, 11, 9),
                          resolution: "recovered")

        day = described_class.new.call(check).find { |entry| entry[:date] == Date.new(2027, 3, 14) }

        expect(day[:downtime_seconds]).to eq(4140)
        expect(day[:uptime]).to be_within(1e-9).of(95.0)
      end
    end
  end

  it "uses one incident query" do
    check = create(:check)
    count = 0
    counter = ->(*, payload) { count += 1 if payload[:sql].include?("incidents") }

    ActiveSupport::Notifications.subscribed(counter, "sql.active_record") { described_class.new.call(check) }

    expect(count).to eq(1)
  end
end
