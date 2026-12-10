require "rails_helper"

RSpec.describe "Alert rules", type: :system do
  let(:user) { create(:user, :with_account, email: "ops@example.com") }
  let!(:channel) { Alerting::EnsureEmailChannel.new(user.memberships.sole).call }

  before { sign_in user }

  it "sets delay and repeat in the modal, updates the summary, and saves them" do
    visit "/monitors/new?kind=http"
    fill_in "URL", with: "https://shop.example.com/"
    summary = find("[data-testid='rule-summary-#{channel.id}']")
    expect(summary).to have_text("Immediately, no repeat")

    click_button "Repeat and delay for #{channel.name}"
    within("dialog[open]") do
      expect(page).to have_text("Notification repeat and delay")
      select "After 5 min", from: "Notify after"
      select "Every 30 min", from: "Repeat every"
      click_button "Done"
    end
    expect(summary).to have_text("After 5 min, repeat every 30 min")

    click_button "Create monitor"
    expect(page).to have_text("Monitor created")
    link = user.accounts.sole.checks.sole.check_alert_channels.sole
    expect(link).to have_attributes(alert_channel_id: channel.id, delay_minutes: 5, repeat_minutes: 30)

    visit "/monitors/#{link.check_id}/edit"
    expect(find("[data-testid='rule-summary-#{channel.id}']")).to have_text("After 5 min, repeat every 30 min")
  end
end
