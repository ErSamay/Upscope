require "rails_helper"

RSpec.describe "Webhooks", type: :system do
  let(:user) { create(:user, :with_account) }
  let(:url) { "https://hooks.example.com/upscope" }

  before do
    sign_in user
    stub_dns("hooks.example.com" => "93.184.215.14")
  end

  it "adds a webhook, reveals the secret and sends a signed test" do
    stub_request(:post, url).to_return(status: 204)

    visit "/integrations"
    within("[data-testid='channel-type-webhook']") { click_link "Add" }
    fill_in "Name", with: "My endpoint"
    fill_in "Webhook URL", with: url
    click_button "Add header"
    find_field("Name", match: :first)
    all("[data-checks--header-rows-target='row']").first.fill_in "Value", with: "ops"
    all("[data-checks--header-rows-target='row']").first.fill_in "Name", with: "X-Team"
    click_button "Add channel"
    expect(page).to have_text("Webhook channel added.")

    channel = user.accounts.sole.alert_channels.webhook.sole
    visit "/integrations/#{channel.id}/edit"
    find("summary", text: "Reveal").click
    expect(page).to have_field(with: channel.signing_secret)
    expect(page).to have_button("Copy")

    perform_enqueued_jobs { click_button "Send test" }
    expect(page).to have_text("Sending a test message...")
    expect(a_request(:post, url).with do |request|
      request.headers["X-Upscope-Event"] == "test" && request.headers["X-Team"] == "ops" &&
        Alerting::WebhookSignature.valid?(channel.signing_secret, request.headers["X-Upscope-Timestamp"], request.body,
                                          request.headers["X-Upscope-Signature"])
    end).to have_been_made
  end
end
