require "rails_helper"

RSpec.describe Monitoring::CreateCheck do
  let(:account) { create(:account) }

  it "saves the check with next_check_at inside one interval" do
    freeze_time do
      check = described_class.new(account: account, params: { target: "https://example.com", interval_seconds: 60 }).call

      expect(check).to be_persisted
      expect(check).to be_pending
      expect(check.account).to eq(account)
      expect(check.next_check_at).to be_between(Time.current, 60.seconds.from_now)
    end
  end

  it "uses rand for jitter within the chosen interval" do
    allow_any_instance_of(described_class).to receive(:rand).with(0..600).and_return(123)

    freeze_time do
      check = described_class.new(account: account, params: { target: "https://example.com", interval_seconds: 600 }).call

      expect(check.next_check_at).to eq(123.seconds.from_now)
    end
  end

  it "returns an unsaved check with errors for invalid input" do
    check = described_class.new(account: account, params: { target: "example.com" }).call

    expect(check).not_to be_persisted
    expect(check.errors[:target]).to include("must start with http:// or https://")
  end

  describe "plan limit (spec 031)" do
    let(:account) { create(:account, :free) }

    it "refuses the monitor over the limit with a base error" do
      Check.insert_all(Array.new(50) { |n| { account_id: account.id, name: "m#{n}", kind: "http", target: "https://m#{n}.example.com",
                                             interval_seconds: 300, timeout_seconds: 30 } })

      check = described_class.new(account: account, params: { target: "https://example.com", interval_seconds: 300 }).call

      expect(check).not_to be_persisted
      expect(check.errors.of_kind?(:base, :plan_limit)).to be(true)
      expect(check.errors[:base]).to eq([ "Your plan allows 50 monitors." ])
    end

    it "locks the account row before counting" do
      statements = []
      counter = ->(*, payload) { statements << payload[:sql] }
      ActiveSupport::Notifications.subscribed(counter, "sql.active_record") do
        described_class.new(account: account, params: { target: "https://example.com", interval_seconds: 300 }).call
      end

      expect(statements.grep(/FROM "accounts".*FOR UPDATE/)).not_to be_empty
    end
  end
end
