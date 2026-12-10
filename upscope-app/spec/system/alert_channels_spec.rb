require "rails_helper"

RSpec.describe "Alert channels", type: :system do
  let(:user) { create(:user, :with_account) }
  let(:slack_url) { "https://hooks.slack.com/services/T0001/B0002/abcdefWXYZ" }

  before do
    sign_in user
    stub_dns("hooks.slack.com" => "52.1.2.3")
  end

  it "adds a Slack channel, sends a test and picks it on a monitor" do
    test_post = stub_request(:post, slack_url).to_return(status: 200, body: "ok")
    check = create(:check, account: user.accounts.sole, name: "Shop")

    visit "/integrations"
    within("[data-testid='channel-type-slack']") { click_link "Add" }
    fill_in "Name", with: "Ops alerts"
    fill_in "Webhook URL", with: slack_url
    click_button "Add channel"

    expect(page).to have_text("Slack channel added.")
    expect(page).to have_text("Ops alerts")

    perform_enqueued_jobs do
      click_button "Actions for Ops alerts"
      click_button "Send test"
      expect(page).to have_text("Sending a test message...")
    end
    expect(test_post).to have_been_requested

    visit "/monitors/#{check.id}/edit"
    expect(page).to have_checked_field("Ops alerts")
  end
end
