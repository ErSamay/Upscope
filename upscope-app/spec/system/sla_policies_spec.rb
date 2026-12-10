require "rails_helper"

RSpec.describe "SLA policies", type: :system do
  let(:owner) { create(:user, :with_account) }
  let(:account) { owner.accounts.sole }

  it "creates a policy with the two-step modal, and the card shows its verdict" do
    create(:check, account: account, name: "api", created_at: 2.days.ago)
    create(:check_group, account: account, name: "Payments")
    sign_in owner

    visit "/settings/sla"
    click_button "Create SLA policy"
    within("dialog[open]") do
      expect(page).to have_text("Step 1 of 2: Monitors")
      find("label", text: "Choose groups").click
      expect(page).to have_field("Payments")
      find("label", text: "Cover all monitors").click
      expect(page).to have_no_field("Payments")
      click_button "Next"
      fill_in "Name", with: "Public API"
      fill_in "Target uptime (%)", with: "99.9"
      fill_in "Warning level (%)", with: "99.95"
      select "Monthly", from: "Period"
      click_button "Create SLA policy"
    end

    expect(page).to have_text("SLA policy Public API created.")
    within("[data-testid='sla-card']") do
      expect(page).to have_text("Public API")
      expect(page).to have_text("Met")
    end
  end
end
