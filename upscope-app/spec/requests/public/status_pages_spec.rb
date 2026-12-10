require "rails_helper"

RSpec.describe "Public status page", type: :request do
  let(:account) { create(:account, timezone: "Asia/Kolkata") }
  let(:page) { create(:status_page, account: account, name: "Acme", slug: "acme") }
  let(:secret_target) { "https://internal-admin.acme.example/healthz?token=s3cret" }

  before do
    check = create(:check, account: account, name: "internal-admin", target: secret_target, status: "down")
    create(:status_page_check, status_page: page, check: check, display_name: "Dashboard")
    create(:incident, check: check, cause_code: "unexpected_status", status_code: 503, cause_message: "Secret error body: db password wrong",
                      details: { "resolved_ip" => "10.1.2.3", "final_url" => secret_target })
  end

  it "shows the page with public data only" do
    get "/status/acme"

    expect(response).to have_http_status(:ok)
    body = response.body
    expect(body).to include("Acme status").and include("Dashboard").and include("Major outage").and include("Powered by Upscope")
    [ secret_target, "internal-admin", "10.1.2.3", "Secret error body", "s3cret", "HTTP 503" ].each do |secret|
      expect(body).not_to include(secret), "leaked #{secret}"
    end
  end

  it "may be cached for 30 seconds and sets no session cookie" do
    get "/status/acme"

    expect(response.headers["Cache-Control"]).to include("max-age=30").and include("public")
    expect(response.headers["Set-Cookie"]).to be_nil
  end

  it "returns a public 404 for an unknown or odd slug" do
    get "/status/nope"
    expect(response).to have_http_status(:not_found)
    expect(response.body).to include("Page not found")

    get "/status/-bad-"
    expect(response).to have_http_status(:not_found)
  end

  it "limits each IP to 120 requests a minute" do
    120.times { get "/status/acme" }
    expect(response).to have_http_status(:ok)

    get "/status/acme"
    expect(response).to have_http_status(:too_many_requests)
  end
  describe "fragment cache" do
    around do |example|
      controller = Public::StatusPagesController
      store, caching = controller.cache_store, controller.perform_caching
      controller.cache_store = ActiveSupport::Cache::MemoryStore.new
      controller.perform_caching = true
      example.run
    ensure
      controller.cache_store = store
      controller.perform_caching = caching
    end

    it "reuses the page for 30 seconds, and rebuilds it when a status changes or the time is up" do
      travel_to(Time.utc(2026, 12, 9, 12, 0, 1)) do
        first = count_queries { get "/status/acme" }
        cached = count_queries { get "/status/acme" }
        expect(cached).to be < first
        expect(response.body).to include("Major outage")

        page.checks.sole.update!(status: "up", status_changed_at: Time.current)
        get "/status/acme"
        expect(response.body).to include("All systems operational")
      end

      travel_to(Time.utc(2026, 12, 9, 12, 0, 31)) do
        expect(count_queries { get "/status/acme" }).to be > count_queries { get "/status/acme" }
      end
    end
  end
  describe "branding and access (spec 022)" do
    it "serves the page on its verified custom domain, and only / there" do
      page.update!(custom_domain: "status.acme.com")
      page.update_columns(domain_status: "verified")

      host! "status.acme.com"
      get "/"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Dashboard")

      get "/login"
      expect(response).to have_http_status(:not_found)
      get "/monitors"
      expect(response).to have_http_status(:not_found)
    end

    it "does not serve a domain that is not verified" do
      page.update!(custom_domain: "status.acme.com")

      host! "status.acme.com"
      get "/status/acme"
      expect(response).to have_http_status(:ok) # the normal address still works on any host
      get "/"
      expect(response).not_to have_http_status(:ok)
    end

    it "sets the theme and accent, and noindex when indexing is off" do
      page.update!(theme: "light", accent_color: "#ff0066", search_indexing: false)

      get "/status/acme"

      expect(response.body).to include('data-theme=light').and include("--color-primary: #ff0066")
      expect(response.body).to include('<meta name="robots" content="noindex, nofollow">')
      expect(response.headers["X-Robots-Tag"]).to eq("noindex, nofollow")
    end

    it "is indexable by default and follows the visitor's system theme" do
      get "/status/acme"

      expect(response.headers["X-Robots-Tag"]).to be_nil
      expect(response.body).not_to include("noindex")
      expect(response.body).to include("prefers-color-scheme: light")
    end

    it "shows the password form until the visitor has the right cookie, and never caches it publicly" do
      page.update!(password_enabled: true, password: "correct horse")

      get "/status/acme"
      expect(response.body).to include("View status").and not_include("Dashboard")
      expect(response.headers["Cache-Control"]).to include("private").and include("no-store")
      expect(response.headers["X-Robots-Tag"]).to eq("noindex, nofollow")

      post "/status/acme/access", params: { password: "correct horse" }
      expect(response).to redirect_to("/status/acme")
      expect(response.headers["Set-Cookie"]).to include("sp_#{page.id}=").and include("httponly").and include("samesite=lax")

      get "/status/acme"
      expect(response.body).to include("Dashboard")
      expect(response.headers["Cache-Control"]).to include("private").and include("no-store")

      page.update!(password: "battery staple")
      get "/status/acme"
      expect(response.body).to include("View status").and not_include("Dashboard")
    end
  end

  it "shows group headings when the page shows groups (spec 025)" do
    group = create(:check_group, account: page.account, name: "Payments")
    create(:status_page_check, status_page: page, check: create(:check, account: page.account, check_group: group))
    page.update!(show_groups: true)

    get "/status/acme"

    expect(response.body).to include('data-testid="service-group"').and include("Payments")
  end
end
