require "rails_helper"

RSpec.describe Ui::CardComponent, type: :component do
  it "renders the title, header actions, body and footer" do
    render_inline(described_class.new(title: "Monitors")) do |card|
      card.with_header_actions { "Header action" }
      card.with_footer { "Footer text" }
      "Body text"
    end

    expect(page).to have_css("h2", text: "Monitors")
    expect(page).to have_css("header", text: "Header action")
    expect(page).to have_css("footer", text: "Footer text")
    expect(page).to have_css("div.p-5", text: "Body text")
  end

  it "renders only the body without title or slots" do
    render_inline(described_class.new(padded: false)) { "Body text" }

    expect(page).to have_no_css("header")
    expect(page).to have_no_css("footer")
    expect(page).to have_no_css(".p-5")
    expect(page).to have_text("Body text")
  end
end
