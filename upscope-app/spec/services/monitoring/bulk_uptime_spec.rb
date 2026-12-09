require "rails_helper"

RSpec.describe Monitoring::BulkUptime do
  let(:now) { Time.utc(2026, 12, 9, 12) }
  let(:range) { (now - 1.day)...now }

  around { |example| travel_to(now) { example.run } }

  def setup_checks(count)
    Array.new(count) do |index|
      create(:check, created_at: now - 2.days).tap do |check|
        create(:incident, :resolved, check: check, started_at: now - (index + 1).hours, resolved_at: now - index.hours)
        create(:check_pause, check: check, started_at: now - 10.hours, ended_at: now - 9.hours) if index.even?
      end
    end
  end

  it "gives the same numbers as one calculator per check" do
    checks = setup_checks(4)

    bulk = described_class.new(now: now).call(checks, range)
    single = checks.to_h { |check| [ check.id, Monitoring::UptimeCalculator.new(check, now: now).percent(range) ] }

    expect(bulk).to eq(single)
  end

  it "uses two queries whatever the number of checks" do
    few = setup_checks(2)
    many = setup_checks(12)

    expect(count_queries { described_class.new(now: now).call(few, range) }).to eq(2)
    expect(count_queries { described_class.new(now: now).call(many, range) }).to eq(2)
  end

  def count_queries(&block)
    count = 0
    counter = ->(*, payload) { count += 1 unless payload[:name] == "SCHEMA" }
    ActiveSupport::Notifications.subscribed(counter, "sql.active_record", &block)
    count
  end
end
