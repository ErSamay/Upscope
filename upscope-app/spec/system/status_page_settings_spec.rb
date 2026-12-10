require "rails_helper"

RSpec.describe "Status page settings", type: :system do
  let(:user) { create(:user, :with_account) }
  let(:account) { user.accounts.sole }
  let!(:status_page) { create(:status_page, account: account, name: "Acme Cloud", slug: "acme-cloud") }

  before do
    create(:status_page_check, status_page: status_page, check: create(:check, account: account, name: "API", status: "up"))
    sign_in user
  end

  it "uploads a logo, picks compact and center, and shows them on the public page" do
    visit "/status_pages/#{status_page.id}/edit"
    click_link "Settings"

    attach_file "Logo", file_fixture("logo.png").expand_path.to_s
    # The radios are visually hidden picture cards: click the card, like a visitor would.
    find("label", text: "Compact").click
    find("label", text: "Logo on center").click
    expect(page).to have_checked_field("status_page_density_compact", visible: :all)
    fill_in "Footer text", with: "Questions? support@acme.example"
    click_button "Save changes"

    expect(page).to have_text("Status page saved.")
    expect(page).to have_css("[data-testid='logo-preview']")

    visit "/status/acme-cloud"
    expect(page).to have_css("[data-testid='page-logo']")
    expect(page).to have_css("[data-testid='page-header'][data-alignment='center']")
    expect(page).to have_css("[data-testid='footer-text']", text: "Questions? support@acme.example")
    expect(page).to have_css(".h-5[role='img']")
    expect(find("[data-testid='page-logo']")["src"]).to include("/rails/active_storage/blobs/proxy/")
  end
end
