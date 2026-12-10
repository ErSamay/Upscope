require "rails_helper"

RSpec.describe "Status pages", type: :request do
  let(:user) { create(:user, :with_account) }
  let(:account) { user.accounts.sole }
  let(:checks) { Array.new(3) { |n| create(:check, account: account, name: "site-#{n}") } }

  before { sign_in user }

  def rows_params(list)
    list.each_with_index.to_h { |(check, position), i| [ i.to_s, { check_id: check.id, position: position, display_name: "" } ] }
  end

  it "shows the empty state, then the list" do
    get "/status_pages"
    expect(response.body).to include("Show your users what is up")

    create(:status_page, account: account, name: "Acme", slug: "acme")
    create(:status_page, name: "Other account", slug: "other")
    get "/status_pages"
    expect(response.body).to include("Acme").and include("/status/acme").and not_include("Other account")
  end

  it "creates a page with monitors in order" do
    post "/status_pages", params: { status_page: { name: "Acme", slug: "acme", show_uptime: "1", show_incidents: "0",
                                                   status_page_checks_attributes: rows_params([ [ checks[2], 0 ], [ checks[0], 1 ] ]) } }

    expect(response).to redirect_to("/status_pages")
    page = account.status_pages.sole
    expect(page).to have_attributes(name: "Acme", slug: "acme", show_uptime: true, show_incidents: false)
    expect(page.checks).to eq([ checks[2], checks[0] ])
  end

  it "reorders, renames and removes monitors" do
    page = create(:status_page, account: account)
    first = create(:status_page_check, status_page: page, check: checks[0], position: 0)
    second = create(:status_page_check, status_page: page, check: checks[1], position: 1)

    patch "/status_pages/#{page.id}", params: { status_page: { status_page_checks_attributes: {
      "0" => { id: first.id, position: 1, display_name: "Main site" },
      "1" => { id: second.id, position: 0, _destroy: "1" },
      "2" => { check_id: checks[2].id, position: 0 }
    } } }

    expect(response).to redirect_to("/status_pages")
    expect(page.reload.status_page_checks.map { [ it.check_id, it.public_name ] }).to eq([ [ checks[2].id, "site-2" ], [ checks[0].id, "Main site" ] ])
  end

  it "shows errors, including another account's monitor" do
    post "/status_pages", params: { status_page: { name: "", slug: "admin", status_page_checks_attributes: rows_params([ [ create(:check), 0 ] ]) } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("is reserved").and include("Monitors must belong to your account")
    expect(StatusPage.count).to eq(0)
  end

  it "deletes a page" do
    page = create(:status_page, account: account)

    delete "/status_pages/#{page.id}"

    expect(response).to redirect_to("/status_pages")
    expect(StatusPage.exists?(page.id)).to be(false)
  end

  it "returns 404 for another account's page" do
    other = create(:status_page)

    get "/status_pages/#{other.id}/edit"

    expect(response).to have_http_status(:not_found)
  end

  it "refuses notify-only members" do
    account.memberships.sole.update_column(:role, "notify_only") # skips the last owner rule (spec 026)

    post "/status_pages", params: { status_page: { name: "Acme", slug: "acme" } }

    expect(StatusPage.count).to eq(0)
  end
  describe "settings (spec 022)" do
    let(:page) { create(:status_page, account: account, password_enabled: true, password: "correct horse") }

    it "saves branding and access settings and keeps a blank password" do
      patch "/status_pages/#{page.id}", params: { tab: "settings", status_page: {
        accent_color: "#112233", theme: "dark", density: "compact", alignment: "center", footer_text: "Hi",
        homepage_url: "https://acme.com", show_branding: "0", search_indexing: "0", password: "", custom_domain: "status.acme.com",
        logo: fixture_file_upload("logo.png", "image/png")
      } }

      expect(response).to redirect_to("/status_pages/#{page.id}/edit?tab=settings")
      page.reload
      expect(page).to have_attributes(accent_color: "#112233", theme: "dark", density: "compact", alignment: "center",
                                      show_branding: false, search_indexing: false, domain_status: "pending")
      expect(page.authenticate_password("correct horse")).to be_truthy
      expect(page.logo).to be_attached
    end

    it "shows the settings tab with the DNS record, and errors" do
      page.update!(custom_domain: "status.acme.com")
      stub_const("ENV", ENV.to_h.merge("STATUS_CNAME_TARGET" => "domains.upscope.example"))

      get "/status_pages/#{page.id}/edit", params: { tab: "settings" }
      expect(response.body).to include("CNAME status.acme.com domains.upscope.example").and include("Waiting for DNS")

      patch "/status_pages/#{page.id}", params: { tab: "settings", status_page: { accent_color: "red", custom_domain: "acme.com" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("must be a hex color").and include("Use a subdomain like status.acme.com")
    end

    it "checks the domain now, and restarts a failed one" do
      page.update!(custom_domain: "status.acme.com")
      page.update_columns(domain_status: "failed", domain_pending_since: 4.days.ago)
      allow(StatusPages::VerifyDomain).to receive(:new).and_return(instance_double(StatusPages::VerifyDomain, call: false))

      post "/status_pages/#{page.id}/domain_verification"

      expect(response).to redirect_to("/status_pages/#{page.id}/edit?tab=settings")
      expect(flash[:notice]).to eq("The DNS record is not there yet. We check again every 10 minutes.")
      expect(page.reload.domain_status).to eq("pending")
      expect(page.domain_pending_since).to be_within(1.second).of(Time.current)
    end
  end
end
