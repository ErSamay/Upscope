require "rails_helper"

RSpec.describe Monitoring::RecordHeartbeat do
  let(:check) { create(:check, :heartbeat, interval_seconds: 300, settings: { grace_seconds: 60 }) }
  let(:now) { Time.current.change(usec: 0) }

  def ping = described_class.new(check.reload, source_ip: "198.51.100.7", now: now).call

  it "stores a passed result and moves the deadline to interval plus grace" do
    transition = ping

    expect(transition).to have_attributes(from: "pending", to: "up")
    expect(check.reload).to have_attributes(status: "up", last_checked_at: now, next_check_at: now + 360.seconds)
    expect(CheckResult.sole).to have_attributes(passed: true, details: { "source_ip" => "198.51.100.7" })
  end

  it "brings a verifying check back up without an incident" do
    check.update_columns(status: "verifying", consecutive_failures: 1, first_failure_at: 1.minute.ago)

    expect { ping }.not_to change(Incident, :count)
    expect(check.reload).to have_attributes(status: "up", consecutive_failures: 0)
  end

  it "resolves the incident of a down check and broadcasts" do
    check.update_columns(status: "down", consecutive_failures: 2, first_failure_at: 10.minutes.ago)
    incident = create(:incident, check: check)

    expect { ping }.to have_enqueued_job(Turbo::Streams::ActionBroadcastJob).at_least(:once)
    expect(incident.reload).to have_attributes(resolution: "recovered")
    expect(check.reload).to be_up
  end

  it "records nothing for a paused check" do
    check.update_columns(status: "paused")

    expect(ping).to be_nil
    expect(CheckResult.count).to eq(0)
  end

  it "keeps the last ping time when an overdue run fails" do
    ping
    travel_to(now + 10.minutes) { Monitoring::RunCheck.new(check.reload).call }

    expect(check.reload).to have_attributes(status: "verifying", last_checked_at: now)
  end
end
