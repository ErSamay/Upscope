require "rails_helper"

RSpec.describe "UI foundation", type: :system do
  before { visit "/dev/ui" }

  it "opens a modal and closes it with Esc" do
    click_button "Open modal"
    expect(page).to have_css("dialog#gallery-modal[open]")

    find("dialog#gallery-modal").send_keys(:escape)
    expect(page).to have_no_css("dialog#gallery-modal[open]")
  end

  it "opens a dropdown and closes it on outside click" do
    click_button "Actions"
    expect(page).to have_css("[role='menuitem']", text: "Edit")

    find("h1", text: "UI gallery").click
    expect(page).to have_no_css("[role='menuitem']", text: "Edit")
  end

  it "closes a flash message on click" do
    within("[data-flash-kind='notice']") { click_button "Close" }

    expect(page).to have_no_css("[data-flash-kind='notice']")
    expect(page).to have_css("[data-flash-kind='alert']")
  end
end
