require "rails_helper"

RSpec.describe "Email alerts", type: :system do
  let(:user) { create(:user, :with_account, email: "owner@example.com") }
  let(:account) { user.accounts.sole }

  before do
    Alerting::EnsureEmailChannel.new(user.memberships.sole).call
    sign_in user
    stub_dns("shop.example.com" => "93.184.215.14")
    ActionMailer::Base.deliveries.clear
  end

  it "emails once when the monitor goes down and once when it is back up" do
    visit "/monitors/new?kind=http"
    expect(page).to have_checked_field("Email: owner@example.com")
    fill_in "URL", with: "https://shop.example.com/"
    click_button "Create monitor"
    expect(page).to have_text("Monitor created")
    check = account.checks.sole
    expect(check.alert_channels.map(&:name)).to eq([ "owner@example.com" ])

    stub_request(:get, "https://shop.example.com/").to_return(status: 503)
    perform_enqueued_jobs { 2.times { Monitoring::RunCheck.new(check.reload).call } }

    expect(ActionMailer::Base.deliveries.map(&:subject)).to eq([ "[Down] shop.example.com is down" ])
    visit "/incidents/#{check.incidents.sole.id}"
    expect(page).to have_text("Email alert sent to owner@example.com (down)")

    stub_request(:get, "https://shop.example.com/").to_return(status: 200)
    perform_enqueued_jobs { Monitoring::RunCheck.new(check.reload).call }

    expect(ActionMailer::Base.deliveries.map(&:subject)).to eq([ "[Down] shop.example.com is down", "[Up] shop.example.com is back up" ])
    expect(page).to have_text("Email alert sent to owner@example.com (up)")
  end
end
