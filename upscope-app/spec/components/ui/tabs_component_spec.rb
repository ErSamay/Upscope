require "rails_helper"

RSpec.describe Ui::TabsComponent, type: :component do
  it "renders link tabs and marks the active one" do
    render_inline(described_class.new(label: "Filter")) do |tabs|
      tabs.with_tab(label: "All", href: "/incidents", active: false)
      tabs.with_tab(label: "Ongoing", href: "/incidents?status=ongoing", active: true)
    end

    expect(page).to have_css("nav[aria-label='Filter'] a", count: 2)
    expect(page).to have_css("a[aria-current='page'][href='/incidents?status=ongoing']", text: "Ongoing")
    expect(page).to have_no_css("a[aria-current][href='/incidents']")
  end
end
