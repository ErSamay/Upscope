require "rails_helper"

RSpec.describe Dashboard::StatusTileComponent, type: :component do
  it "links and colors the count by tone" do
    render_inline(described_class.new(label: "Up", count: 42, tone: :up, href: "/monitors?status=up"))

    expect(page).to have_link(href: "/monitors?status=up")
    expect(page).to have_css("span.text-up", text: "42")
  end

  it "mutes a zero" do
    render_inline(described_class.new(label: "Down", count: 0, tone: :down, href: "/monitors?status=down"))

    expect(page).to have_css("span.text-fg-muted", text: "0")
    expect(page).to have_no_css("a.border-l-down")
  end

  it "marks the Down tile above zero" do
    render_inline(described_class.new(label: "Down", count: 1, tone: :down, href: "/monitors?status=down"))

    expect(page).to have_css("a.border-l-down span.text-down", text: "1")
  end

  it "rejects an unknown tone" do
    expect { described_class.new(label: "X", count: 1, tone: :pink, href: "/") }.to raise_error(ArgumentError)
  end
end
