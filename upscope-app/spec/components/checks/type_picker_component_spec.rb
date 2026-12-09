require "rails_helper"

RSpec.describe Checks::TypePickerComponent, type: :component do
  it "renders one card per type, in registry order, linking to the form" do
    render_inline(described_class.new)

    links = page.all("li a")
    expect(links.size).to eq(Monitoring::CheckTypes::ALL.size)
    expect(links.map { it[:href] }).to eq(Monitoring::CheckTypes::ALL.map { "/monitors/new?kind=#{it.key}" })
    expect(links.first).to have_text("HTTP(S)")
    expect(links.first).to have_text("Check that a website or API answers.")
    expect(page).to have_link(href: "/monitors/new?kind=keyword", text: "Keyword")
    expect(page).to have_css("li a svg", count: links.size)
  end
end
