require "rails_helper"

RSpec.describe "Maintenance windows", type: :system do
  let(:user) { create(:user, :with_account) }

  before do
    create(:check, account: user.accounts.sole, name: "API")
    sign_in user
  end

  it "creates a weekly window, with fields that switch by kind, and lists the next occurrence" do
    visit "/maintenance"
    click_link "New maintenance window", match: :first

    expect(page).to have_no_text("Days of the week")
    select "Weekly", from: "Repeat"
    expect(page).to have_text("Days of the week")
    expect(page).to have_no_field("Day of the month")
    select "Monthly", from: "Repeat"
    expect(page).to have_field("Day of the month")
    select "Weekly", from: "Repeat"

    fill_in "Name", with: "Sunday upgrade"
    check "Sun"
    find("label", text: "All monitors, including new ones").click
    expect(page).to have_text("Add monitors")
    fill_in "monitor-search", with: "API"
    click_button "Add API"
    click_button "Save window"

    expect(page).to have_text("Maintenance window saved.")
    row = find("[data-testid='maintenance-window']", text: "Sunday upgrade")
    expect(row).to have_text("Every Sunday")
    expect(row.find("[data-testid='next-occurrence']")).to have_text("Next: Sun")
    expect(MaintenanceWindow.sole.checks.map(&:name)).to eq([ "API" ])
  end
end
