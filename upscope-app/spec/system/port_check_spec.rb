require "rails_helper"

RSpec.describe "Port monitor", type: :system do
  let(:user) { create(:user, :with_account) }

  before { sign_in user }

  it "shows the port field only for Custom and saves the preset port" do
    visit "/monitors/new?kind=port"
    expect(page).to have_field("Port number")

    select "PostgreSQL (5432)", from: "Port"
    expect(page).to have_no_field("Port number")

    select "Custom", from: "Port"
    expect(page).to have_field("Port number")

    select "SSH (22)", from: "Port"
    fill_in "Host", with: "db.example.com"
    click_button "Create monitor"

    expect(page).to have_text("Monitor created.")
    expect(page).to have_text("db.example.com:22")
    expect(user.accounts.sole.checks.sole.settings).to eq("preset" => "ssh", "port" => 22)
  end
end
