require "rails_helper"

RSpec.describe "Auth", type: :system do
  it "signs up, confirms, logs in and logs out" do
    visit "/signup"
    fill_in "Full name", with: "Jane Doe"
    fill_in "Email", with: "jane@example.com"
    fill_in "Password", with: "password123"
    click_button "Create account"

    expect(page).to have_text("Check your email to confirm your account.")
    expect(page).to have_current_path("/login")
    expect(User.last.timezone).not_to be_blank

    link = ActionMailer::Base.deliveries.last.body.encoded[%r{http://[^"]+/confirmation\?confirmation_token=[^"]+}]
    visit URI.parse(CGI.unescapeHTML(link)).request_uri
    expect(page).to have_text("Your email is confirmed. You can log in now.")

    fill_in "Email", with: "jane@example.com"
    fill_in "Password", with: "password123"
    click_button "Log in"
    expect(page).to have_text("Welcome to Upscope, Jane Doe")

    within("[data-testid='sidebar']") do
      click_button "Open account menu"
      click_button "Log out"
    end
    expect(page).to have_text("You are logged out.")
    expect(page).to have_current_path("/login")
  end
end
