require "rails_helper"

RSpec.describe "App shell", type: :system do
  let(:user) { create(:user, :with_account, name: "Samay Jain", email: "samay@example.com", password: "password123") }

  def log_in
    visit "/login"
    fill_in "Email", with: user.email
    fill_in "Password", with: "password123"
    click_button "Log in"
  end

  it "shows the sidebar and empty state, opens the account menu and logs out" do
    log_in

    within("[data-testid='sidebar']") do
      expect(page).to have_css("a[aria-current='page']", text: "Dashboard")
      expect(page).to have_text("Samay Jain")
      click_button "Open account menu"
      expect(page).to have_text("samay@example.com")
      click_button "Log out"
    end

    expect(page).to have_current_path("/login")
    expect(page).to have_text("You are logged out.")
  end

  it "opens and closes the drawer on a phone" do
    page.current_window.resize_to(390, 844)
    log_in

    expect(page).to have_no_css("[data-testid='sidebar']")
    click_button "Open menu"
    within("[data-testid='drawer']") { expect(page).to have_link("Dashboard") }

    find("body").send_keys(:escape)
    expect(page).to have_no_css("[data-testid='drawer']")

    click_button "Open menu"
    within("[data-testid='drawer']") { click_button "Close menu" }
    expect(page).to have_no_css("[data-testid='drawer']")
  ensure
    page.current_window.resize_to(1400, 900)
  end
end
