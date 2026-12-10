require "rails_helper"

RSpec.describe "Settings", type: :system do
  let(:user) { create(:user, :with_account, name: "Ana") }

  it "changes name and timezone, sets up 2FA from the shown secret, then logs in with a code" do
    sign_in user
    visit "/monitors"
    find("[data-testid='sidebar'] button[aria-haspopup]", match: :first).click
    within("[data-testid='sidebar']") { click_link "Settings" }

    expect(page).to have_current_path("/settings/profile")
    fill_in "Full name", with: "Ana Bose"
    select "(GMT+05:30) Asia/Kolkata", from: "Timezone"
    click_button "Save"
    expect(page).to have_text("Profile saved.")
    expect(user.reload).to have_attributes(name: "Ana Bose", timezone: "Asia/Kolkata")

    click_link "Security"
    click_link "Set up 2FA"
    expect(page).to have_css("[data-testid='qr-code'] svg")
    secret = find("[data-testid='otp-secret']").text
    fill_in "Code from your app", with: ROTP::TOTP.new(secret).now
    click_button "Turn on"
    expect(page).to have_text("Your backup codes")
    expect(all("[data-testid='backup-codes'] li").size).to eq(10)
    click_link "I saved them"
    expect(page).to have_css("[data-testid='two-factor-state']", text: "On since")

    find("[data-testid='sidebar'] button[aria-haspopup]", match: :first).click
    within("[data-testid='sidebar']") { click_button "Log out" }
    expect(page).to have_current_path("/login")

    fill_in "Email", with: user.email
    fill_in "Password", with: "password123"
    click_button "Log in"
    expect(page).to have_current_path("/login/two_factor")
    travel 31.seconds do
      fill_in "Code", with: ROTP::TOTP.new(secret).now
      click_button "Verify"
      expect(page).to have_current_path("/")
    end
  end
end
