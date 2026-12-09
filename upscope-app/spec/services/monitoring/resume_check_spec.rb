require "rails_helper"

RSpec.describe Monitoring::ResumeCheck do
  let(:check) { create(:check, status: "up") }

  it "resumes as pending, due now, and closes the pause" do
    Monitoring::PauseCheck.new(check).call

    travel_to(2.hours.from_now.change(usec: 0)) do
      expect(described_class.new(check.reload).call).to be(true)

      expect(check.reload).to have_attributes(status: "pending", status_changed_at: Time.current, next_check_at: Time.current)
      expect(check.pauses.sole.ended_at).to eq(Time.current)
    end
  end

  it "broadcasts the row" do
    check.update_columns(status: "paused")
    expect(Turbo::StreamsChannel).to receive(:broadcast_replace_later_to)

    described_class.new(check).call
  end

  it "does nothing for a check that is not paused" do
    expect(described_class.new(check).call).to be(false)
    expect(check.reload.status).to eq("up")
  end
end
