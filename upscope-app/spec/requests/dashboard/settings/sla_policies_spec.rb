require "rails_helper"

RSpec.describe "Settings: SLA policies", type: :request do
  let(:owner) { create(:user, :with_account) }
  let(:account) { owner.accounts.sole }

  it "creates, shows, edits and deletes a policy, keeping group ids in the workspace" do
    group = create(:check_group, account: account, name: "Payments")
    foreign = create(:check_group)
    sign_in owner

    get "/settings/sla"
    expect(response.body).to include("Make a named promise.")

    post "/settings/sla", params: { sla_policy: { name: "API", target_percent: "99.9", warning_percent: "99.95", period: "quarterly",
                                                  covers_all: "false", check_group_ids: [ "", group.id, foreign.id ] } }
    policy = account.sla_policies.sole
    expect(policy).to have_attributes(name: "API", period: "quarterly", covers_all: false, check_group_ids: [ group.id ])

    get "/settings/sla"
    expect(response.body).to include("API").and include("No monitors")
    get "/settings/sla/#{policy.id}"
    expect(response.body).to include("Last 6 periods")

    patch "/settings/sla/#{policy.id}", params: { sla_policy: { name: "API v2", covers_all: "true" } }
    expect(policy.reload).to have_attributes(name: "API v2", covers_all: true)

    delete "/settings/sla/#{policy.id}"
    expect(SlaPolicy.exists?(policy.id)).to be(false)
  end

  it "shows errors for a warning at or below the target" do
    sign_in owner

    post "/settings/sla", params: { sla_policy: { name: "X", target_percent: "99.9", warning_percent: "99.9", period: "monthly", covers_all: "true" } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("must be greater than the target")
  end

  it "lets members look but not change" do
    policy = create(:sla_policy, account: account)
    member = create(:membership, account: account, role: "member")
    sign_in member.user

    get "/settings/sla/#{policy.id}"
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("Edit")
    delete "/settings/sla/#{policy.id}"
    expect(SlaPolicy.exists?(policy.id)).to be(true)
  end

  it "returns 404 for another account's policy" do
    sign_in owner

    get "/settings/sla/#{create(:sla_policy).id}"

    expect(response).to have_http_status(:not_found)
  end
end
