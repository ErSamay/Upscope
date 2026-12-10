require "rails_helper"

RSpec.describe Checks::BulkDailyUptimeQuery do
  let(:now) { Time.utc(2026, 12, 9, 12) }

  it "gives the same days as DailyUptimeQuery per check, with two queries in total" do
    travel_to(now) do
      checks = Array.new(3) { create(:check, created_at: now - 20.days) }
      create(:incident, check: checks[0], started_at: now - 2.days, resolved_at: now - 2.days + 1.hour, resolution: "recovered")
      create(:incident, check: checks[1], started_at: now - 30.minutes)
      create(:check_pause, check: checks[2], started_at: now - 5.days, ended_at: now - 4.days)

      result = nil
      expect(count_queries { result = described_class.new.call(checks, days: 30, now: now) }).to eq(2)

      checks.each do |check|
        expect(result[check.id][:days]).to eq(Checks::DailyUptimeQuery.new.call(check, days: 30, now: now))
      end
    end
  end

  it "weights the whole period by monitored time" do
    travel_to(now) do
      check = create(:check, created_at: now - 2.days)
      create(:incident, check: check, started_at: now - 1.hour, resolved_at: now, resolution: "recovered")

      percent = described_class.new.call([ check ], days: 90, now: now)[check.id][:percent]

      expect(percent).to be_within(1e-9).of((2.days - 1.hour) / 2.days.to_f * 100)
    end
  end
end
