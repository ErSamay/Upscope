require "rails_helper"

RSpec.describe Ui::PaginationComponent, type: :component do
  def pagy_for(count:, page:)
    Pagy::Method # loads Pagy::Request, as a controller including Pagy::Method does
    request = Pagy::Request.new(request: { base_url: "http://example.com", path: "/monitors", params: {} })
    Pagy::Offset.new(count: count, page: page, limit: 25, request: request)
  end

  it "renders nothing for one page" do
    render_inline(described_class.new(pagy: pagy_for(count: 25, page: 1)))

    expect(page).to have_no_css("nav")
  end

  it "renders page links for many pages" do
    render_inline(described_class.new(pagy: pagy_for(count: 100, page: 2)))

    expect(page).to have_css(".ui-pagination nav.pagy[aria-label='Pages']")
    expect(page).to have_css("a[aria-current='page']", text: "2")
    expect(page).to have_css("a[href*='page=3']", text: "3")
    expect(page).to have_css("a[href*='page=4']", text: "4")
  end
end
