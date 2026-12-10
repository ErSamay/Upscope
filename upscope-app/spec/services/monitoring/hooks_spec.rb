require "rails_helper"

RSpec.describe Monitoring::Hooks do
  let(:outcome) { Monitoring::Outcome.fail(error_code: "timeout") }

  def transition(from, to)
    Monitoring::Transition.new(check_id: 7, from: from, to: to, at: Time.current, first_failure_at: nil)
  end

  let(:incident) { instance_double(Incident) }
  let(:dispatch) { instance_double(Alerting::Dispatch, call: []) }
  let(:subscriber_schedule) { instance_double(StatusPages::ScheduleSubscriberNotifications, call: nil) }

  before { allow(StatusPages::ScheduleSubscriberNotifications).to receive(:new).and_return(subscriber_schedule) }

  it "schedules status page subscriber emails for down, also during a storm, and for up (spec 023)" do
    allow(Incidents::OpenIncident).to receive(:new).and_return(instance_double(Incidents::OpenIncident, call: incident))
    allow(Alerting::StormGuard).to receive(:new).and_return(instance_double(Alerting::StormGuard, call: :suppressed))
    expect(StatusPages::ScheduleSubscriberNotifications).to receive(:new).with(incident, :down).and_return(subscriber_schedule)
    described_class.after_transition(transition("verifying", "down"), outcome)

    allow(Incidents::ResolveIncident).to receive(:new).and_return(instance_double(Incidents::ResolveIncident, call: incident))
    allow(Alerting::Dispatch).to receive(:new).and_return(dispatch)
    expect(StatusPages::ScheduleSubscriberNotifications).to receive(:new).with(incident, :up).and_return(subscriber_schedule)
    described_class.after_transition(transition("down", "up"), outcome)
  end

  it "opens an incident and sends down alerts when the check went down" do
    down = transition("verifying", "down")
    expect(Incidents::OpenIncident).to receive(:new).with(down, outcome).and_return(instance_double(Incidents::OpenIncident, call: incident))
    expect(Alerting::StormGuard).to receive(:new).with(incident).and_return(instance_double(Alerting::StormGuard, call: :normal))
    expect(Alerting::Dispatch).to receive(:new).with(source: incident, event: :down).and_return(dispatch)

    described_class.after_transition(down, outcome)
  end

  it "sends no down alert when the incident joined an alert storm (spec 020)" do
    down = transition("verifying", "down")
    allow(Incidents::OpenIncident).to receive(:new).and_return(instance_double(Incidents::OpenIncident, call: incident))
    allow(Alerting::StormGuard).to receive(:new).with(incident).and_return(instance_double(Alerting::StormGuard, call: :suppressed))
    expect(Alerting::Dispatch).not_to receive(:new)

    described_class.after_transition(down, outcome)
  end

  it "resolves the incident and sends up alerts when the check recovered" do
    up = transition("down", "up")
    expect(Incidents::ResolveIncident).to receive(:new).with(check_id: 7, at: up.at, resolution: :recovered)
                                                       .and_return(instance_double(Incidents::ResolveIncident, call: incident))
    expect(Alerting::Dispatch).to receive(:new).with(source: incident, event: :up).and_return(dispatch)

    described_class.after_transition(up, outcome)
  end

  it "sends no up alert when there was no open incident (for example resolved by pause)" do
    allow(Incidents::ResolveIncident).to receive(:new).and_return(instance_double(Incidents::ResolveIncident, call: nil))
    expect(Alerting::Dispatch).not_to receive(:new)

    described_class.after_transition(transition("down", "up"), outcome)
  end

  it "never dispatches for a paused resolve, which does not go through the hooks" do
    check = create(:check)
    create(:incident, check: check)
    expect(Alerting::Dispatch).not_to receive(:new)

    Incidents::ResolveIncident.new(check_id: check.id, at: Time.current, resolution: :paused).call
  end

  [ %w[up verifying], %w[verifying up], %w[pending up], %w[down down], %w[up up] ].each do |from, to|
    it "does nothing for #{from} to #{to}" do
      expect(Incidents::OpenIncident).not_to receive(:new)
      expect(Incidents::ResolveIncident).not_to receive(:new)

      described_class.after_transition(transition(from, to), outcome)
    end
  end
end
