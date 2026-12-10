require "rails_helper"

RSpec.describe "Monthly reports", type: :request do
  let(:user) { create(:user, :with_account) }
  let(:account) { user.accounts.sole }

  before do
    account.update!(created_at: 3.months.ago)
    sign_in user
  end

  it "lists full past months and shows one" do
    create(:check, account: account, name: "api", created_at: 3.months.ago)
    last = 1.month.ago.to_date.beginning_of_month

    get "/reports"
    expect(response.body).to include(last.strftime("%B %Y"))
    expect(response.body).not_to include(Date.current.strftime("%B %Y"))

    get "/reports/#{last.strftime('%Y-%m')}"
    expect(response.body).to include("Report for #{last.strftime('%B %Y')}").and include("api")
  end

  it "returns 404 for an invalid month" do
    get "/reports/2026-13"

    expect(response).to have_http_status(:not_found)
  end

  it "returns 404 for the current month" do
    get "/reports/#{Date.current.strftime('%Y-%m')}"

    expect(response).to have_http_status(:not_found)
  end

  it "returns 404 for a month before the workspace existed" do
    get "/reports/2000-01"

    expect(response).to have_http_status(:not_found)
  end

  it "is linked from the dashboard home" do
    create(:check, account: account)

    get "/"

    expect(response.body).to include("Monthly reports")
  end
end
