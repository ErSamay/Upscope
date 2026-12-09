require "rails_helper"

RSpec.describe Checks::ResponseTimeSeriesQuery do
  let(:now) { Time.utc(2026, 12, 9, 12, 7) }
  let(:check) { create(:check) }

  around { |example| travel_to(now) { example.run } }

  def result(at, ms, passed: true)
    CheckResult.insert!({ check_id: check.id, checked_at: at, passed: passed, response_time_ms: ms })
  end

  describe "24h" do
    let(:query) { described_class.new(check, "24h", now: now) }

    it "averages passed results in 15 minute buckets and leaves gaps as nil" do
      result(Time.utc(2026, 12, 9, 12, 1), 100)
      result(Time.utc(2026, 12, 9, 12, 5), 200)
      result(Time.utc(2026, 12, 9, 12, 6), 5000, passed: false)
      result(Time.utc(2026, 12, 9, 11, 50), 90)
      result(Time.utc(2026, 12, 8, 11, 0), 999) # before the range
      CheckResult.insert!({ check_id: create(:check).id, checked_at: now - 1.minute, passed: true, response_time_ms: 1 })

      points = query.call

      expect(points.size).to eq(96)
      expect(points.last).to eq([ Time.utc(2026, 12, 9, 12, 0), 150.0 ])
      expect(points[-2]).to eq([ Time.utc(2026, 12, 9, 11, 45), 90.0 ])
      expect(points[-3]).to eq([ Time.utc(2026, 12, 9, 11, 30), nil ])
      expect(query.range).to eq(Time.utc(2026, 12, 8, 12, 15)...Time.utc(2026, 12, 9, 12, 15))
      expect(query.note_key).to be_nil
    end
  end

  describe "7d" do
    it "uses the hourly stats" do
      CheckStatHourly.create!(check: check, bucket_start: Time.utc(2026, 12, 9, 11), checks_count: 4, responses_count: 4,
                              response_time_sum_ms: 800)
      CheckStatHourly.create!(check: check, bucket_start: Time.utc(2026, 12, 9, 10), checks_count: 2, failures_count: 2)

      query = described_class.new(check, "7d", now: now)
      points = query.call

      expect(points.size).to eq(168)
      expect(points[-2]).to eq([ Time.utc(2026, 12, 9, 11), 200.0 ])
      expect(points[-3]).to eq([ Time.utc(2026, 12, 9, 10), nil ])
      expect(points.last).to eq([ Time.utc(2026, 12, 9, 12), nil ])
      expect(query.note_key).to eq("grouped_by_hour")
    end
  end

  describe "30d" do
    it "uses the daily stats" do
      CheckStatDaily.create!(check: check, bucket_date: Date.new(2026, 12, 8), checks_count: 3, responses_count: 3,
                             response_time_sum_ms: 450)

      query = described_class.new(check, "30d", now: now)
      points = query.call

      expect(points.size).to eq(30)
      expect(points.first.first).to eq(Time.utc(2026, 11, 10))
      expect(points[-2]).to eq([ Time.utc(2026, 12, 8), 150.0 ])
      expect(query.note_key).to eq("grouped_by_day")
    end
  end

  it "rejects an unknown range" do
    expect { described_class.new(check, "1y") }.to raise_error(ArgumentError)
  end
end
