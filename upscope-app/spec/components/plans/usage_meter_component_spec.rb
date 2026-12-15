require "rails_helper"

RSpec.describe Plans::UsageMeterComponent, type: :component do
  it "shows used of limit, warn at 90% and down over the limit" do
    render_inline(described_class.new(label: "Monitors", used: 12, limit: 50))
    expect(page).to have_text("Monitors").and have_text("12 of 50")
    expect(page).to have_css(".bg-primary[style='width: 24%']")

    render_inline(described_class.new(label: "Monitors", used: 45, limit: 50))
    expect(page).to have_css(".bg-warn")

    render_inline(described_class.new(label: "Seats", used: 2, limit: 0))
    expect(page).to have_css(".bg-down[style='width: 100%']")
  end
end
