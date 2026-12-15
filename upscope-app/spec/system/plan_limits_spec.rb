require "rails_helper"

RSpec.describe "Plan limits", type: :system do
  it "shows a Free workspace at its monitor limit the error with an Upgrade link to the plan page" do
    owner = create(:user, :with_account)
    account = owner.accounts.sole.tap { it.update!(plan_key: "free") }
    Check.insert_all(Array.new(50) { |n| { account_id: account.id, name: "m#{n}", kind: "http", target: "https://m#{n}.example.com",
                                           interval_seconds: 300, timeout_seconds: 30 } })
    sign_in owner

    visit "/monitors/new?kind=http"
    fill_in "URL", with: "https://example.com"
    click_button "Create monitor"

    within("[data-testid='form-base-errors']") do
      expect(page).to have_text("Your plan allows 50 monitors.")
      click_link "Upgrade"
    end

    expect(page).to have_text("Usage on the Free plan")
    expect(page).to have_text("50 of 50")
    expect(find("[data-testid='plan-badge']")).to have_text("Free")
  end
end
