require "rails_helper"

RSpec.describe "Dashboard", type: :system do
  let(:user) { create(:user, :with_account) }
  let(:account) { user.accounts.sole }

  before do
    sign_in user
    stub_dns("api.example.com" => "93.184.215.14")
  end

  it "shows the tiles and puts a monitor that goes down in Down right now without a reload" do
    create(:check, account: account, name: "Blog", status: "up")
    api = create(:check, account: account, name: "API", status: "up", target: "https://api.example.com/")

    visit "/"
    expect(page).to have_text("All monitors are up.")
    expect(page).to have_css("a[href='/monitors?status=up']", text: "2")
    expect(page).to have_css("turbo-cable-stream-source[connected]", visible: :all)
    page.execute_script("window.notReloaded = true")

    stub_request(:get, "https://api.example.com/").to_return(status: 503)
    perform_enqueued_jobs { 2.times { Monitoring::RunCheck.new(api.reload).call } }

    within("section, div", text: "Down right now", match: :first) { expect(page).to have_link("API") }
    expect(page).to have_css("a.border-l-down[href='/monitors?status=down']", text: "1")
    expect(page).to have_text("HTTP 503")
    expect(page.evaluate_script("window.notReloaded")).to be(true)
  end
end
