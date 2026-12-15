require "rails_helper"

RSpec.describe "API keys", type: :system do
  let(:owner) { create(:user, :with_account) }

  it "creates a key shown once, then revokes it" do
    sign_in owner
    visit "/integrations"

    click_button "Create API key"
    within("dialog[open]") do
      fill_in "Name", with: "Terraform"
      choose "Read and write"
      click_button "Create"
      expect(page).to have_text("Copy your key now. You will not see it again.")
      expect(page).to have_text(/ups_test_\w{32}/)
      click_link "Done"
    end

    row = find("[data-testid='api-key-row']", text: "Terraform")
    expect(row).to have_text("Read and write")
    expect(page).to have_no_text(/ups_test_\w{32}/)

    row.click_button "Revoke"
    within("dialog[open]") { click_button "Revoke" }

    expect(page).to have_text("API key Terraform revoked.")
    expect(find("[data-testid='api-key-row']", text: "Terraform")).to have_text("Revoked")
  end
end
