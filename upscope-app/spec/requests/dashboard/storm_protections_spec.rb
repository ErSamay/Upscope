require "rails_helper"

RSpec.describe "Alert storm protection settings", type: :request do
  let(:user) { create(:user, :with_account) }
  let(:account) { user.accounts.sole }
  let(:valid) { { storm_protection_enabled: "1", storm_threshold_type: "count", storm_threshold_value: "8", storm_window_seconds: "600" } }

  before { sign_in user }

  it "shows the card on the Integrations page" do
    get "/integrations"

    page = Capybara.string(response.body)
    expect(page).to have_css("[data-testid='storm-protection']", text: "When many monitors fail at the same time")
    expect(page).to have_css("form[action='/integrations/storm_protection']")
  end

  it "saves the settings" do
    patch "/integrations/storm_protection", params: { account: valid }

    expect(response).to redirect_to("/integrations")
    expect(account.reload).to have_attributes(storm_protection_enabled: true, storm_threshold_value: 8, storm_window_seconds: 600)
    follow_redirect!
    expect(response.body).to include("Alert storm protection saved")
  end

  it "shows errors and keeps the old values" do
    patch "/integrations/storm_protection", params: { account: valid.merge(storm_threshold_value: "1", storm_window_seconds: "90") }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("must be in 2..1000").and include("is not included in the list")
    expect(account.reload.storm_protection_enabled).to be(false)
  end

  it "refuses members" do
    account.memberships.sole.update_column(:role, "member") # skips the last owner rule (spec 026)

    patch "/integrations/storm_protection", params: { account: valid }

    expect(account.reload.storm_protection_enabled).to be(false)
  end

  it "filters incidents by storm and badges storm incidents" do
    storm = create(:alert_storm, account: account)
    inside = create(:incident, check: create(:check, account: account, name: "In the storm"), alert_storm: storm)
    create(:incident, check: create(:check, account: account, name: "Alone"))

    get "/incidents", params: { storm_id: storm.id }
    expect(response.body).to include("Incidents of alert storm ##{storm.id}").and include("In the storm")
    expect(response.body).not_to include("Alone")

    get "/incidents/#{inside.id}"
    expect(Capybara.string(response.body)).to have_link("Part of alert storm ##{storm.id}", href: "/incidents?storm_id=#{storm.id}")
  end
end
