require "rails_helper"

RSpec.describe Ui::PageHeaderComponent, type: :component do
  it "renders the title as h1 and the actions slot" do
    render_inline(described_class.new(title: "Monitors")) { |header| header.with_actions { "New monitor" } }

    expect(page).to have_css("h1", text: "Monitors")
    expect(page).to have_css("header div", text: "New monitor")
  end

  it "renders without actions" do
    render_inline(described_class.new(title: "Dashboard"))

    expect(page).to have_css("h1", text: "Dashboard")
    expect(page).to have_no_css("header div")
  end
end
