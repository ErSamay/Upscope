require "rails_helper"

RSpec.describe Incidents::StatusBadgeComponent, type: :component do
  it "shows Ongoing in the down tone" do
    render_inline(described_class.new(incident: build(:incident)))

    expect(page).to have_css("span.text-down", text: "Ongoing")
  end

  it "shows Resolved in the up tone" do
    render_inline(described_class.new(incident: build(:incident, :resolved)))

    expect(page).to have_css("span.text-up", text: "Resolved")
  end
end
