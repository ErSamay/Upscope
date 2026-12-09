require "rails_helper"

RSpec.describe "Keyword monitor", type: :system do
  let(:user) { create(:user, :with_account) }

  before { sign_in user }

  it "picks Keyword, creates the monitor and shows its type in the list" do
    visit "/monitors"
    click_link "New monitor", match: :first
    click_link "Keyword"

    fill_in "URL", with: "https://shop.example.com"
    fill_in "Keyword", with: "Add to cart"
    choose "Keyword is found"
    click_button "Create monitor"

    expect(page).to have_text("Monitor created.")
    check = user.accounts.sole.checks.sole
    expect(check).to have_attributes(kind: "keyword", settings: { "keyword" => "Add to cart", "keyword_mode" => "absent", "case_sensitive" => false })

    visit "/monitors"
    within("#check_#{check.id}") { expect(page).to have_text("Keyword") }
  end
end
