require "rails_helper"

RSpec.describe "Monitors list", type: :system do
  let(:user) { create(:user, :with_account) }
  let(:account) { user.accounts.sole }

  before { sign_in user }

  it "searches and filters into the URL" do
    create(:check, account: account, name: "Shop API", status: "down")
    create(:check, account: account, name: "Docs API", status: "up")
    create(:check, account: account, name: "Blog", status: "up")

    visit "/monitors"
    fill_in "Search monitors", with: "api"
    expect(page).to have_css("tbody tr", count: 2)
    expect(page).to have_current_path("/monitors?q=api&status=&kind=&sort=name")

    select "Down", from: "Status"
    expect(page).to have_css("tbody tr", count: 1)
    expect(page).to have_text("Shop API")
    expect(page).to have_current_path(/status=down/)
  end

  it "pauses from the row menu" do
    check = create(:check, account: account, name: "Shop", status: "up")

    visit "/monitors"
    within("#check_#{check.id}") do
      click_button "Actions for Shop"
      click_button "Pause"
    end

    expect(page).to have_text("Monitor paused.")
    within("#check_#{check.id}") { expect(page).to have_text("Paused") }
    expect(check.reload).to be_paused
  end

  it "pauses two with the bulk bar and deletes with the modal" do
    first, second, third = %w[Alpha Beta Gamma].map { |name| create(:check, account: account, name: name, status: "up") }

    visit "/monitors"
    check "Select Alpha"
    check "Select Beta"
    expect(page).to have_text("2 selected")
    click_button "Pause"

    expect(page).to have_text("2 monitors paused.")
    expect([ first, second, third ].map { |c| c.reload.status }).to eq(%w[paused paused up])

    check "Select all monitors on this page"
    expect(page).to have_text("3 selected")
    within("[role='region'][aria-label='Bulk actions']") { click_button "Delete" }
    within("dialog#bulk-delete-modal") do
      expect(page).to have_text("Delete 3 monitors? This cannot be undone.")
      click_button "Delete"
    end

    expect(page).to have_text("3 monitors deleted.")
    expect(account.checks.count).to eq(0)
  end
end
