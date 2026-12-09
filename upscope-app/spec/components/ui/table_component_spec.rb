require "rails_helper"

RSpec.describe Ui::TableComponent, type: :component do
  it "renders column headers and rows in a card" do
    render_inline(described_class.new(columns: %w[Status Name])) do |table|
      table.with_row { "<td>Up</td><td>Shop</td>".html_safe }
      table.with_row { "<td>Down</td><td>Blog</td>".html_safe }
    end

    expect(page).to have_css("section table thead th[scope='col']", count: 2)
    expect(page).to have_css("th", text: "Status")
    expect(page).to have_css("tbody tr", count: 2)
    expect(page).to have_css("tbody tr:first-child td", text: "Shop")
  end

  it "renders whole rows from block content" do
    render_inline(described_class.new(columns: %w[Name])) { '<tr id="check_1"><td>Shop</td></tr>'.html_safe }

    expect(page).to have_css("tbody tr#check_1 td", text: "Shop")
  end

    it "renders an empty body without rows" do
    render_inline(described_class.new(columns: %w[Name]))

    expect(page).to have_no_css("tbody tr")
  end
end
