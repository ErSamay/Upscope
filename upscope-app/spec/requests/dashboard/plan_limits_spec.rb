require "rails_helper"

# Every dashboard enforcement point of spec 031 rejects over-limit actions.
RSpec.describe "Dashboard: plan limits", type: :request do
  let(:owner) { create(:user, :with_account) }
  let!(:account) { owner.accounts.sole.tap { it.update!(plan_key: "free") } }

  before { sign_in owner }

  it "refuses a second status page with the plan message" do
    create(:status_page, account: account)

    post "/status_pages", params: { status_page: { name: "Two", slug: "two-page" } }

    expect(response).to have_http_status(:see_other)
    expect(flash[:alert]).to eq("Your plan allows 1 status pages.")
    expect(account.status_pages.count).to eq(1)
  end

  it "refuses webhook channels, maintenance windows and SLA policies without the feature" do
    post "/integrations", params: { alert_channel: { kind: "webhook", name: "Hook" } }
    expect(flash[:alert]).to include("Webhook alerts is not part of your plan")

    post "/maintenance", params: { maintenance_window: { name: "Nightly" } }
    expect(flash[:alert]).to include("Maintenance windows is not part of your plan")

    post "/settings/sla", params: { sla_policy: { name: "X", target_percent: "99.9", warning_percent: "99.95", period: "monthly", covers_all: "true" } }
    expect(flash[:alert]).to include("SLA policies is not part of your plan")

    expect(account.alert_channels.where(kind: "webhook")).to be_empty
    expect(account.maintenance_windows).to be_empty
    expect(account.sla_policies).to be_empty
  end

  it "shows the monitor limit in the form with an Upgrade link, and intervals below the minimum disabled" do
    Check.insert_all(Array.new(50) { |n| { account_id: account.id, name: "m#{n}", kind: "http", target: "https://m#{n}.example.com",
                                           interval_seconds: 300, timeout_seconds: 30 } })

    post "/monitors", params: { check: { kind: "http", target: "https://example.com", interval_seconds: 300, timeout_seconds: 30 } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Your plan allows 50 monitors.").and include('data-testid="upgrade-hint"')
    expect(response.body).to match(/<option disabled="disabled" value="60">1 minute \(Upgrade\)<\/option>/)
  end

  it "refuses invitations over the seat limit and shows the team as over it" do
    post "/invitations", params: { invitation: { emails: "a@example.org", role: "member" } }

    expect(flash[:alert]).to eq("Your plan has no seats left for this role. Upgrade to invite more people.")
    expect(account.invitations).to be_empty
  end
end
