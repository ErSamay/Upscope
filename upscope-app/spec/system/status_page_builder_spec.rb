require "rails_helper"

RSpec.describe "Status page builder", type: :system do
  let(:user) { create(:user, :with_account) }
  let(:account) { user.accounts.sole }

  before do
    %w[Alpha Bravo Charlie].each { |name| create(:check, account: account, name: name, status: "up") }
    sign_in user
  end

  def add(name)
    fill_in "Add monitors", with: name
    within("[data-testid='monitor-results']") { click_button "Add #{name}" }
    expect(page).to have_css("[data-testid='selected-monitors'] li:not(.hidden)", text: name)
  end

  it "builds a page, reorders monitors and shows them on the public page" do
    visit "/status_pages"
    click_link "New status page", match: :first
    fill_in "Name", with: "Acme Cloud"
    expect(page).to have_field("Page address", with: "acme-cloud")

    add("Alpha")
    add("Bravo")
    add("Charlie")
    within(all("[data-testid='selected-monitors'] li").last) { click_button "Move up" }
    within(all("[data-testid='selected-monitors'] li")[1]) { fill_in "Display name", with: "Charlie service" }
    click_button "Create status page"

    expect(page).to have_text("Status page created.")
    status_page = account.status_pages.sole
    expect(status_page.status_page_checks.map(&:public_name)).to eq([ "Alpha", "Charlie service", "Bravo" ])

    visit "/status/acme-cloud"
    expect(page).to have_css("[data-testid='overall-status']", text: "All systems operational")
    expect(all("[data-testid='service-name']").map(&:text)).to eq([ "Alpha", "Charlie service", "Bravo" ])
  end
end
