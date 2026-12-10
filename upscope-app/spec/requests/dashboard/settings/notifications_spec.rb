require "rails_helper"

RSpec.describe "Settings: notifications", type: :request do
  let(:user) { create(:user, :with_account) }

  before { sign_in user }

  it "toggles the monthly report" do
    get "/settings/notifications"
    expect(response.body).to include("Monthly email report")

    patch "/settings/notifications", params: { user: { monthly_report_enabled: "0" } }
    expect(user.reload.monthly_report_enabled).to be(false)

    patch "/settings/notifications", params: { user: { monthly_report_enabled: "1" } }
    expect(user.reload.monthly_report_enabled).to be(true)
  end
end
