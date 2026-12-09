require "rails_helper"

RSpec.describe "Advanced HTTP settings", type: :system do
  let(:user) { create(:user, :with_account) }

  before { sign_in user }

  it "adds and removes header rows, and shows the body only for POST" do
    visit "/monitors/new"
    click_link "HTTP(S)"
    fill_in "URL", with: "https://example.com/api"
    find("summary", text: "Advanced settings").click

    expect(page).to have_no_field("Request body")
    select "POST", from: "Method"
    expect(page).to have_field("Request body")

    click_button "Add header"
    click_button "Add header"
    rows = all("[data-checks--header-rows-target='row']")
    expect(rows.size).to eq(2)
    rows[0].fill_in "Name", with: "Content-Type"
    rows[0].fill_in "Value", with: "application/json"
    rows[1].fill_in "Name", with: "X-Remove-Me"
    rows[1].click_button "Remove header"
    expect(page).to have_css("[data-checks--header-rows-target='row']", count: 1)

    fill_in "Request body", with: '{"ping":1}'
    click_button "Create monitor"

    expect(page).to have_text("Monitor created.")
    check = user.accounts.sole.checks.sole
    expect(check.typed_settings.http_method).to eq("POST")
    expect(check.typed_secrets).to have_attributes(headers: [ { "name" => "Content-Type", "value" => "application/json" } ], body: '{"ping":1}')
    expect(page).to have_css("span", text: /\APOST\z/)
  end
end
