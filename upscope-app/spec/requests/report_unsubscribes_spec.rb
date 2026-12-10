require "rails_helper"

RSpec.describe "Turn off monthly reports", type: :request do
  let(:user) { create(:user) }
  let(:path) { "/reports/unsubscribe/#{user.report_unsubscribe_token}" }

  it "changes nothing on GET and turns reports off on POST" do
    get path
    expect(response.body).to include("Turn off monthly reports?")
    expect(user.reload.monthly_report_enabled).to be(true)

    post path
    expect(response.body).to include("Monthly reports are off")
    expect(user.reload.monthly_report_enabled).to be(false)
  end

  it "accepts the one-click POST of a mail client without a CSRF token" do
    ActionController::Base.allow_forgery_protection = true
    post path
    expect(user.reload.monthly_report_enabled).to be(false)
  ensure
    ActionController::Base.allow_forgery_protection = false
  end

  it "returns 404 for an unknown token" do
    get "/reports/unsubscribe/#{'x' * 32}"

    expect(response).to have_http_status(:not_found)
  end
end
