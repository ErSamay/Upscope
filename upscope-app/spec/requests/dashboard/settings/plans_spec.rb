require "rails_helper"

RSpec.describe "Settings: plan", type: :request do
  let(:owner) { create(:user, :with_account) }
  let(:account) { owner.accounts.sole }

  it "shows usage and the plan comparison to owners" do
    account.update!(plan_key: "free")
    create_list(:check, 2, account: account)
    sign_in owner

    get "/settings/plan"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Usage on the Free plan").and include("2 of 50")
    expect(response.body).to include("Business").and include("$79 per month").and include("Contact us")
    expect(response.body).not_to include("You are over a limit of your plan")

    create_list(:status_page, 2, account: account)
    get "/settings/plan"
    expect(response.body).to include("You are over a limit of your plan")
  end

  it "is not for members, who see only the badge" do
    sign_in create(:membership, account: account, role: "member").user

    get "/settings/plan"
    expect(response).to have_http_status(:see_other)

    get "/monitors"
    expect(response.body).to include('data-testid="plan-badge"')
  end

  it "shows Upgrade in the sidebar unless on the top plan" do
    sign_in owner
    get "/monitors"
    expect(response.body).not_to include(">Upgrade<")

    account.update!(plan_key: "starter")
    get "/monitors"
    expect(response.body).to include(">Upgrade<")
  end
end
