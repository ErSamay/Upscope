require "rails_helper"

RSpec.describe Incidents::TimelineComponent, type: :component do
  let(:incident) { create(:incident, cause_code: "unexpected_status", status_code: 503) }

  it "renders each kind, newest first" do
    create(:incident_event, incident: incident, kind: "opened", occurred_at: Time.utc(2026, 12, 9, 10),
                            data: { cause_code: "unexpected_status" })
    create(:incident_event, incident: incident, kind: "resolved", occurred_at: Time.utc(2026, 12, 9, 12, 13),
                            data: { duration_seconds: 7980, resolution: "recovered" })

    render_inline(described_class.new(incident: incident.reload))

    items = page.all("li")
    expect(items.first).to have_text("Monitor is up again. Down for 2h 13m")
    expect(items.first).to have_text("Dec 9, 2026 12:13")
    expect(items.last).to have_text("Monitor went down. Cause: HTTP 503")
    expect(page).to have_css("li svg.text-up")
    expect(page).to have_css("li svg.text-down")
  end

  it "shows a message without events" do
    render_inline(described_class.new(incident: incident))

    expect(page).to have_text("No events yet.")
  end
end
