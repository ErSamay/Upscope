require "rails_helper"

RSpec.describe Ui::PageHeaderComponent, type: :component do
  it "renders the title as h1 and the actions slot" do
    render_inline(described_class.new(title: "Monitors")) { |header| header.with_actions { "New monitor" } }

    expect(page).to have_css("h1", text: "Monitors")
    expect(page).to have_css("header > div:nth-child(2)", text: "New monitor")
  end

  it "renders without actions" do
    render_inline(described_class.new(title: "Dashboard"))

    expect(page).to have_css("h1", text: "Dashboard")
    expect(page).to have_css("header > div", count: 1)
  end

  it "renders a badge next to the title" do
    render_inline(described_class.new(title: "Incident on Shop")) { |header| header.with_badge { "Ongoing" } }

    expect(page).to have_css("header > div:first-child", text: "Incident on ShopOngoing")
  end
end
