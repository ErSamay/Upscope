require "rails_helper"

RSpec.describe Monitoring::RecordStats do
  let(:check) { create(:check) }
  let(:at) { Time.utc(2026, 12, 9, 10, 15) }

  def record(outcome, time = at)
    described_class.new(check, outcome, time).call
  end

  it "inserts hourly and daily rows, then increments them" do
    record(Monitoring::Outcome.pass(response_time_ms: 200))
    record(Monitoring::Outcome.pass(response_time_ms: 100))
    record(Monitoring::Outcome.fail(error_code: "timeout"))

    hourly = check.hourly_stats.sole
    expect(hourly.bucket_start).to eq(Time.utc(2026, 12, 9, 10))
    expect(hourly).to have_attributes(checks_count: 3, failures_count: 1, responses_count: 2,
                                      response_time_sum_ms: 300, response_time_min_ms: 100, response_time_max_ms: 200)

    daily = check.daily_stats.sole
    expect(daily.bucket_date).to eq(Date.new(2026, 12, 9))
    expect(daily).to have_attributes(checks_count: 3, failures_count: 1, response_time_min_ms: 100, response_time_max_ms: 200)
  end

  it "keeps min and max null when no result had a response time" do
    record(Monitoring::Outcome.fail(error_code: "timeout"))

    expect(check.hourly_stats.sole).to have_attributes(responses_count: 0, response_time_sum_ms: 0,
                                                       response_time_min_ms: nil, response_time_max_ms: nil)
  end

  it "uses separate buckets per UTC hour and day" do
    record(Monitoring::Outcome.pass(response_time_ms: 50), Time.utc(2026, 12, 9, 23, 59))
    record(Monitoring::Outcome.pass(response_time_ms: 50), Time.utc(2026, 12, 10, 0, 1))

    expect(check.hourly_stats.count).to eq(2)
    expect(check.daily_stats.pluck(:bucket_date)).to contain_exactly(Date.new(2026, 12, 9), Date.new(2026, 12, 10))
  end

  it "is removed with the check" do
    record(Monitoring::Outcome.pass(response_time_ms: 50))

    expect { check.destroy! }.to change(CheckStatHourly, :count).by(-1).and change(CheckStatDaily, :count).by(-1)
  end
end
