require "rails_helper"

RSpec.describe Incidents::OpenIncident do
  let(:check) { create(:check, status: "down") }
  let(:first_failure) { 1.minute.ago.change(usec: 0) }
  let(:transition) do
    Monitoring::Transition.new(check_id: check.id, from: "verifying", to: "down", at: Time.current.change(usec: 0),
                               first_failure_at: first_failure)
  end
  let(:outcome) do
    Monitoring::Outcome.fail(error_code: "unexpected_status", error_message: "HTTP 503", status_code: 503,
                             response_time_ms: 80, details: { resolved_ip: "93.184.215.14" })
  end

  it "creates the incident and its opened event from the outcome" do
    incident = described_class.new(transition, outcome).call

    expect(incident).to have_attributes(account_id: check.account_id, check_id: check.id, started_at: first_failure,
                                        cause_code: "unexpected_status", cause_message: "HTTP 503", status_code: 503,
                                        details: { "resolved_ip" => "93.184.215.14" }, resolved_at: nil)
    expect(incident.events.sole).to have_attributes(kind: "opened", occurred_at: transition.at,
                                                    data: { "cause_code" => "unexpected_status" })
  end

  it "uses the transition time without first_failure_at" do
    incident = described_class.new(transition.with(first_failure_at: nil), outcome).call

    expect(incident.started_at).to eq(transition.at)
  end

  it "truncates a long message" do
    long = outcome.with(error_message: "x" * 900)

    expect(described_class.new(transition, long).call.cause_message.length).to eq(500)
  end

  it "is safe to repeat" do
    first = described_class.new(transition, outcome).call
    second = described_class.new(transition, outcome).call

    expect(second).to eq(first)
    expect(Incident.count).to eq(1)
    expect(IncidentEvent.count).to eq(1)
  end

  it "refreshes the list, the detail page and the dashboard" do
    expect(Turbo::StreamsChannel).to receive(:broadcast_refresh_later_to).with(check.account, :incidents)
    expect(Turbo::StreamsChannel).to receive(:broadcast_refresh_later_to).with(an_instance_of(Incident))
    expect(Turbo::StreamsChannel).to receive(:broadcast_refresh_later_to).with(check.account, :dashboard)

    described_class.new(transition, outcome).call
  end
end
