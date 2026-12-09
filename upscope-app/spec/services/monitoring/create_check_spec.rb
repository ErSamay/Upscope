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
end
