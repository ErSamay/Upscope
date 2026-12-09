require "rails_helper"

RSpec.describe "Monitors CRUD", type: :system do
  let(:user) { create(:user, :with_account) }

  before { sign_in user }

  it "creates, lists, edits and deletes a monitor" do
    visit "/"
    within("[data-testid='sidebar']") { click_link "Monitors" }
    expect(page).to have_text("No monitors yet")
    within("[data-testid='sidebar']") { expect(page).to have_css("a[aria-current='page']", text: "Monitors") }

    click_link "New monitor", match: :first
    click_link "HTTP(S)"
    fill_in "URL", with: "https://example.com"
    select "1 minute", from: "Check interval"
    select "10 seconds", from: "Timeout"
    click_button "Create monitor"

    expect(page).to have_text("Monitor created.")
    expect(page).to have_css("h1", text: "example.com")
    expect(page).to have_text("Every 1 min")
    expect(page).to have_text("Never checked")

    within("[data-testid='sidebar']") { click_link "Monitors" }
    expect(page).to have_link("example.com")
    expect(page).to have_text("Not checked yet")

    click_link "example.com"
    click_link "Edit"
    fill_in "Friendly name", with: "Example shop"
    click_button "Save changes"
    expect(page).to have_text("Monitor updated.")
    expect(page).to have_css("h1", text: "Example shop")

    click_link "Edit"
    click_button "Delete monitor"
    within("dialog#delete-check-modal") do
      expect(page).to have_text("Delete Example shop? Its history will be removed. This cannot be undone.")
      click_button "Delete"
    end

    expect(page).to have_text("Monitor deleted.")
    expect(page).to have_text("No monitors yet")
    expect(Check.count).to eq(0)
  end
end
