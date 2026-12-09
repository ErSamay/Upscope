require "rails_helper"

RSpec.describe Monitoring::ClaimDueChecks do
  def db_now
    Check.connection.select_value("SELECT now()")
  end

  it "claims due active checks only and moves next_check_at by the interval" do
    due = create(:check, interval_seconds: 60, next_check_at: 1.minute.ago)
    verifying = create(:check, status: "verifying", next_check_at: 2.minutes.ago)
    create(:check, next_check_at: 5.minutes.from_now)
    create(:check, status: "paused", next_check_at: 1.minute.ago)
    create(:check, status: "maintenance", next_check_at: 1.minute.ago)
    create(:check, next_check_at: nil)

    ids = described_class.new.call

    expect(ids).to contain_exactly(due.id, verifying.id)
    expect(due.reload.next_check_at).to be_within(1.second).of(db_now + 60.seconds)
  end

  it "claims the most overdue first and respects the limit" do
    older = create(:check, next_check_at: 10.minutes.ago)
    create(:check, next_check_at: 1.minute.ago)

    expect(described_class.new.call(limit: 1)).to eq([ older.id ])
  end

  it "does not claim the same check twice" do
    create(:check, interval_seconds: 60, next_check_at: 1.minute.ago)

    expect(described_class.new.call.size).to eq(1)
    expect(described_class.new.call).to be_empty
  end

  it "binds the limit as a value" do
    expect { described_class.new.call(limit: "1; DROP TABLE checks") }.to raise_error(ArgumentError)
  end

  it "never claims a pending heartbeat waiting for its first ping" do
    heartbeat = create(:check, :heartbeat)

    expect(described_class.new.call).not_to include(heartbeat.id)
  end
end
