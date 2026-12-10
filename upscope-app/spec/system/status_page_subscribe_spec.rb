require "rails_helper"

RSpec.describe "Subscribing to a status page", type: :system do
  include ActiveJob::TestHelper

  before { create(:status_page, name: "Acme Cloud", slug: "acme-cloud") }

  it "subscribes, opens the confirmation email link, and sees the notice" do
    visit "/status/acme-cloud"
    find("summary", text: "Subscribe to updates").click
    fill_in "Email", with: "reader@example.org"
    perform_enqueued_jobs { click_button "Subscribe" }

    expect(page).to have_text("Check your inbox to confirm.")
    mail = ActionMailer::Base.deliveries.last
    expect(mail.subject).to eq("Confirm your subscription to Acme Cloud status")

    link = mail.text_part.body.decoded[%r{http://\S+/confirmation}]
    visit URI(link).path

    expect(page).to have_text("You are subscribed.")
    expect(StatusPageSubscriber.sole).to be_confirmed
  end
end
