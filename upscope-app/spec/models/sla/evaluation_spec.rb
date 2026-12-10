require "rails_helper"

RSpec.describe Sla::Evaluation do
  let(:account) { create(:account) }
  let(:policy) { create(:sla_policy, account: account, target_percent: 99, warning_percent: 99.5) }
  let(:period) { Time.zone.parse("2026-11-01")...Time.zone.parse("2026-12-01") }
  let(:now) { Time.zone.parse("2026-12-01") }

  def check_down(name, minutes)
    check = create(:check, account: account, name: name, created_at: Time.zone.parse("2026-10-01"))
    if minutes.positive?
      started = Time.zone.parse("2026-11-10")
      create(:incident, :resolved, check: check, started_at: started, resolved_at: started + minutes.minutes)
    end
    check
  end

  it "takes the verdict from the lowest monitor uptime and gives each monitor its budget" do
    check_down("good", 0)
    bad = check_down("bad", 300) # 300 minutes of 43,200 is 99.306%

    evaluation = described_class.new(policy, period: period, now: now)

    expect(evaluation.lowest_uptime).to be_within(0.001).of(99.306)
    expect(evaluation.verdict).to eq("at_risk")
    expect(evaluation.worst.check).to eq(bad)
    expect(evaluation.worst.budget).to have_attributes(total_seconds: 25_920, used_seconds: 18_000)
    expect(evaluation.troubled_count).to eq(1)
    expect(evaluation.rows.map(&:verdict)).to eq(%w[at_risk met])
  end

  it "is breached below the target and has no data without monitors" do
    check_down("worse", 600)

    expect(described_class.new(policy, period: period, now: now).verdict).to eq("breached")
    expect(described_class.new(create(:sla_policy, account: account, covers_all: false), period: period, now: now).verdict).to eq("no_data")
  end

  it "uses a fixed number of queries" do
    check_down("a", 5)
    described_class.new(policy, period: period, now: now).verdict # loads the policy's account once
    few = count_queries { described_class.new(policy, period: period, now: now).verdict }
    3.times { |n| check_down("m#{n}", 5) }

    expect(count_queries { described_class.new(policy, period: period, now: now).verdict }).to eq(few)
  end
end
