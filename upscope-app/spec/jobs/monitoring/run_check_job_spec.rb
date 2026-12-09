require "rails_helper"

RSpec.describe Monitoring::RunCheckJob do
  it "runs on the checks queue with a concurrency limit per check" do
    expect(described_class.new(1).queue_name).to eq("checks")
    expect(described_class.concurrency_limit).to eq(1)
    expect(described_class.concurrency_on_conflict).to eq(:discard)
  end

  it "calls RunCheck" do
    check = create(:check)
    expect(Monitoring::RunCheck).to receive(:new).with(check).and_return(instance_double(Monitoring::RunCheck, call: nil))

    described_class.perform_now(check.id)
  end

  %w[paused maintenance].each do |status|
    it "skips a #{status} check" do
      check = create(:check, status: status)
      expect(Monitoring::RunCheck).not_to receive(:new)

      described_class.perform_now(check.id)
    end
  end

  it "discards a deleted check quietly" do
    expect { described_class.perform_now(-1) }.not_to raise_error
  end
end
