require "rails_helper"

RSpec.describe Monitoring::ApplyResult do
  let(:check) { create(:check, interval_seconds: 300, next_check_at: 5.minutes.from_now) }
  let(:pass) { Monitoring::Outcome.pass(response_time_ms: 120, status_code: 200, details: { final_url: "https://x" }) }
  let(:fail_outcome) { Monitoring::Outcome.fail(error_code: "timeout", error_message: "x" * 600) }

  def apply(outcome, at = Time.current)
    described_class.new(check, outcome, at).call
  end

  it "writes the result, the stats and the status on a pass" do
    freeze_time do
      transition = apply(pass)

      result = check.check_results.sole
      expect(result).to have_attributes(passed: true, response_time_ms: 120, status_code: 200, checked_at: Time.current)
      expect(result.details).to eq("final_url" => "https://x")
      expect(check.hourly_stats.count).to eq(1)
      expect(check.reload).to have_attributes(status: "up", consecutive_failures: 0, last_checked_at: Time.current,
                                              status_changed_at: Time.current, last_response_time_ms: 120)
      expect(transition).to have_attributes(check_id: check.id, from: "pending", to: "up", at: Time.current)
    end
  end

  it "goes verifying on the first failure, sets first_failure_at and schedules the re-check" do
    check.update_columns(status: "up")

    freeze_time do
      transition = apply(fail_outcome)

      expect(check.reload).to have_attributes(status: "verifying", consecutive_failures: 1, first_failure_at: Time.current)
      expect(check.next_check_at).to eq(20.seconds.from_now)
      expect(check.check_results.sole.error_message.length).to eq(500)
      expect(transition.first_failure_at).to eq(Time.current)
    end
  end

  it "keeps an earlier next_check_at when verifying" do
    check.update_columns(status: "up", interval_seconds: 30, next_check_at: 10.seconds.from_now)
    original = check.next_check_at

    apply(fail_outcome)

    expect(check.reload.next_check_at).to be_within(0.001).of(original)
  end

  it "goes down on the second failure and keeps the first failure time" do
    first = 1.minute.ago
    check.update_columns(status: "verifying", consecutive_failures: 1, first_failure_at: first)

    transition = apply(fail_outcome)

    expect(check.reload).to have_attributes(status: "down", consecutive_failures: 2)
    expect(check.first_failure_at).to be_within(0.001).of(first)
    expect(transition).to be_went_down
    expect(transition.first_failure_at).to be_within(0.001).of(first)
  end

  it "recovers, clears first_failure_at and returns the value before it was cleared" do
    first = 3.minutes.ago
    check.update_columns(status: "down", consecutive_failures: 4, first_failure_at: first, status_changed_at: 2.minutes.ago)

    transition = apply(pass)

    expect(check.reload).to have_attributes(status: "up", consecutive_failures: 0, first_failure_at: nil)
    expect(transition).to be_recovered
    expect(transition.first_failure_at).to be_within(0.001).of(first)
  end

  it "does not change status_changed_at when the status stays the same" do
    earlier = 1.hour.ago
    check.update_columns(status: "up", status_changed_at: earlier)

    transition = apply(pass)

    expect(check.reload.status_changed_at).to be_within(0.001).of(earlier)
    expect(transition).not_to be_changed
  end

  %w[paused maintenance].each do |status|
    it "writes nothing for a #{status} check" do
      check.update_columns(status: status)

      expect(apply(pass)).to be_nil
      expect(CheckResult.count).to eq(0)
      expect(CheckStatHourly.count).to eq(0)
      expect(check.reload.status).to eq(status)
    end
  end

  it "sees a pause made after the check was loaded" do
    Check.where(id: check.id).update_all(status: "paused")

    expect(apply(pass)).to be_nil
    expect(CheckResult.count).to eq(0)
  end
end
