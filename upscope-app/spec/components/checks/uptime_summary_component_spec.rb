require "rails_helper"

RSpec.describe Checks::UptimeSummaryComponent, type: :component do
  it "shows each period with its color and incident count" do
    render_inline(described_class.new(periods: [
      { label: "24 hours", percent: 100.0, incidents: 0 },
      { label: "7 days", percent: 99.5, incidents: 1 },
      { label: "30 days", percent: 98.0, incidents: 3 },
      { label: "365 days", percent: nil, incidents: 0 }
    ]))

    expect(page).to have_css("p.text-up", text: "100%")
    expect(page).to have_css("p.text-warn", text: "99.500%")
    expect(page).to have_css("p.text-down", text: "98.000%")
    expect(page).to have_css("p.text-fg-muted", text: "No data")
    expect(page).to have_text("0 incidents")
    expect(page).to have_text("1 incident")
    expect(page).to have_text("3 incidents")
  end
end
