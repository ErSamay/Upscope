require "rails_helper"
require "net/http"

RSpec.describe "Heartbeat monitor", type: :system do
  let(:user) { create(:user, :with_account) }

  before { sign_in user }

  it "creates a heartbeat, shows its URL, and goes up when the URL is called" do
    visit "/monitors/new"
    click_link "Heartbeat"
    fill_in "Friendly name", with: "Nightly backup"
    click_button "Create monitor"

    expect(page).to have_text("Monitor created.")
    check = user.accounts.sole.checks.sole
    expect(page).to have_field(with: check.heartbeat_url)
    expect(page).to have_button("Copy")
    expect(page).to have_text("Not checked yet")

    server = Capybara.current_session.server
    response = Net::HTTP.get_response(URI("http://#{server.host}:#{server.port}/hb/#{check.heartbeat_token}"))
    expect(response.body).to eq("OK")

    visit "/monitors/#{check.id}"
    expect(page).to have_text("Up")
    expect(page).to have_text(/Last ping .* ago/)
  end
end
