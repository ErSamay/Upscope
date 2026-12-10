require "rails_helper"

# Spec 020. A real multi-thread test would need tests without transactions and table cleanup, which is a destructive
# database action (AGENTS.md guardrail 4). This proves the lock is taken first; PostgreSQL guarantees the rest.
RSpec.describe Alerting::StormGuard, "advisory lock" do
  let(:account) { create(:account, storm_protection_enabled: true, storm_threshold_value: 2) }

  def incident = create(:incident, check: create(:check, account: account))

  def statements
    sql = []
    callback = ->(*, payload) { sql << payload[:sql] unless payload[:name] == "SCHEMA" }
    ActiveSupport::Notifications.subscribed(callback, "sql.active_record") { yield }
    sql
  end

  it "takes the account's advisory lock before counting" do
    first = incident
    sql = statements { described_class.new(first).call }

    lock = sql.index { it.include?("pg_advisory_xact_lock(#{account.id})") }
    count = sql.index { it.include?("COUNT(") }
    expect(lock).not_to be_nil
    expect(count).not_to be_nil
    expect(lock).to be < count
  end

  it "creates one storm from two calls at the threshold" do
    a = incident
    b = incident

    expect([ described_class.new(a).call, described_class.new(b).call ]).to eq(%i[suppressed suppressed])
    expect(AlertStorm.count).to eq(1)
    expect(AlertStorm.sole.incidents).to contain_exactly(a, b)
  end
end
