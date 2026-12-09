require "rails_helper"

RSpec.describe "Incidents", type: :system do
  let(:user) { create(:user, :with_account) }
  let!(:check) { create(:check, account: user.accounts.sole, name: "Flaky site", target: "https://flaky.example.com/") }

  before do
    sign_in user
    stub_dns("flaky.example.com" => "93.184.215.14")
  end

  it "opens an incident after two failures and resolves it live" do
    stub_request(:get, "https://flaky.example.com/").to_return(status: 503)
    2.times { Monitoring::RunCheck.new(check.reload).call }
    incident = check.incidents.sole

    visit "/incidents"
    expect(page).to have_link("Flaky site")
    expect(page).to have_text("Ongoing")
    expect(page).to have_text("HTTP 503")

    click_link "Flaky site"
    expect(page).to have_css("h1", text: "Incident on Flaky site")
    expect(page).to have_css("turbo-cable-stream-source[connected]", visible: :all)

    stub_request(:get, "https://flaky.example.com/").to_return(status: 200)
    perform_enqueued_jobs { Monitoring::RunCheck.new(check.reload).call }

    expect(page).to have_text("Monitor is up again. Down for")
    expect(page).to have_text("Resolved because")
    expect(incident.reload).not_to be_ongoing
  end
end
