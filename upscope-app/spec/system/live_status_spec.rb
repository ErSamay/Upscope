require "rails_helper"

RSpec.describe "Live status", type: :system do
  let(:user) { create(:user, :with_account) }
  let!(:check) { create(:check, account: user.accounts.sole, name: "Down site", target: "https://down.example.com/") }

  before do
    sign_in user
    stub_dns("down.example.com" => "93.184.215.14")
    stub_request(:get, "https://down.example.com/").to_return(status: 503)
  end

  it "turns the row to Verifying without a reload" do
    visit "/monitors"
    within("#check_#{check.id}") { expect(page).to have_text("Not checked yet") }
    expect(page).to have_css("turbo-cable-stream-source[connected]", visible: :all)

    perform_enqueued_jobs { Monitoring::RunCheck.new(check).call }

    within("#check_#{check.id}") do
      expect(page).to have_text("Verifying")
      expect(page).to have_text("ago")
    end
  end
end
