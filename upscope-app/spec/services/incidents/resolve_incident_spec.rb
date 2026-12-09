require "rails_helper"

RSpec.describe Incidents::ResolveIncident do
  let(:check) { create(:check) }

  it "resolves the open incident with the reason and a resolved event" do
    incident = create(:incident, check: check, started_at: 10.minutes.ago.change(usec: 0))
    at = Time.current.change(usec: 0)

    result = described_class.new(check_id: check.id, at: at, resolution: :recovered).call

    expect(result).to eq(incident)
    expect(incident.reload).to have_attributes(resolved_at: at, resolution: "recovered")
    expect(incident.events.sole).to have_attributes(kind: "resolved", occurred_at: at,
                                                    data: { "duration_seconds" => 600, "resolution" => "recovered" })
  end

  it "accepts paused" do
    create(:incident, check: check)

    expect(described_class.new(check_id: check.id, at: Time.current, resolution: "paused").call.resolution).to eq("paused")
  end

  it "does nothing without an open incident" do
    create(:incident, :resolved, check: check)

    expect(described_class.new(check_id: check.id, at: Time.current, resolution: :recovered).call).to be_nil
    expect(IncidentEvent.count).to eq(0)
  end

  it "clamps resolved_at to started_at when the clock is behind" do
    incident = create(:incident, check: check, started_at: Time.current.change(usec: 0))

    described_class.new(check_id: check.id, at: 5.seconds.ago, resolution: :recovered).call

    expect(incident.reload.resolved_at).to eq(incident.started_at)
    expect(incident.events.sole.data["duration_seconds"]).to eq(0)
  end

  it "rejects an unknown resolution" do
    expect { described_class.new(check_id: check.id, at: Time.current, resolution: :deleted) }.to raise_error(ArgumentError)
  end

  it "refreshes the list, the detail page and the dashboard" do
    create(:incident, check: check)
    expect(Turbo::StreamsChannel).to receive(:broadcast_refresh_later_to).with(check.account, :incidents)
    expect(Turbo::StreamsChannel).to receive(:broadcast_refresh_later_to).with(an_instance_of(Incident))
    expect(Turbo::StreamsChannel).to receive(:broadcast_refresh_later_to).with(check.account, :dashboard)

    described_class.new(check_id: check.id, at: Time.current, resolution: :recovered).call
  end
end
