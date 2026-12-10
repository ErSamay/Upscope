require "rails_helper"

RSpec.describe "Monitor groups and tags", type: :system do
  let(:user) { create(:user, :with_account) }
  let(:account) { user.accounts.sole }
  let!(:check) { create(:check, account: account, name: "API") }

  before do
    create(:check, account: account, name: "Website")
    sign_in user
  end

  it "creates a group from the form modal, adds tags, groups the list and filters by tag" do
    visit "/monitors/#{check.id}/edit"
    select "New group...", from: "Group"
    within("dialog[open]") do
      fill_in "Group name", with: "Payments"
      click_button "Add group"
    end
    expect(page).to have_no_css("dialog[open]")
    expect(page).to have_select("Group", selected: "Payments")

    fill_in "tag-input", with: "EU"
    find_field("tag-input").send_keys(:enter)
    fill_in "tag-input", with: "critical,"
    expect(page).to have_css("[data-tag='eu']").and have_css("[data-tag='critical']")
    click_button "Save changes"
    expect(page).to have_text("Monitor updated.")
    expect(check.reload.tags.map(&:name)).to contain_exactly("eu", "critical")

    visit "/monitors?group_by=group"
    headers = all("[data-testid='group-header']").map(&:text)
    expect(headers.first).to include("Payments")
    expect(headers.last).to include("No group")

    visit "/monitors"
    select "eu", from: "tag_id"
    expect(page).to have_link("API")
    expect(page).to have_no_link("Website")
  end
end
