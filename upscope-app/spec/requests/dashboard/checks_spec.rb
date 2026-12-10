require "rails_helper"

RSpec.describe "Monitors", type: :request do
  def count_queries(&block)
    count = 0
    counter = ->(*, payload) { count += 1 unless payload[:name] == "SCHEMA" || payload[:sql].start_with?("SAVEPOINT", "RELEASE") }
    ActiveSupport::Notifications.subscribed(counter, "sql.active_record", &block)
    count
  end

  let(:user) { create(:user, :with_account) }
  let(:account) { user.accounts.sole }
  let(:other_check) { create(:check) }
  let(:valid_params) { { check: { target: "https://example.com", name: "", interval_seconds: 60, timeout_seconds: 10 } } }

  context "when logged out" do
    it "redirects every action to /login" do
      check = create(:check)
      requests = [
        -> { get "/monitors" }, -> { get "/monitors/new" }, -> { post "/monitors", params: valid_params },
        -> { get "/monitors/#{check.id}" }, -> { get "/monitors/#{check.id}/edit" }, -> { patch "/monitors/#{check.id}", params: valid_params },
        -> { delete "/monitors/#{check.id}" }
      ]

      requests.each do |request|
        request.call
        expect(response).to redirect_to("/login")
      end
      expect(Check.count).to eq(1)
    end
  end

  context "when logged in" do
    before { sign_in user }

    describe "GET /monitors" do
      it "shows the empty state" do
        get "/monitors"

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("No monitors yet", "Add a URL and Upscope will check it for you.")
      end

      it "lists only this account's monitors, ordered by name" do
        create(:check, account: account, name: "beta")
        create(:check, account: account, name: "Alpha", interval_seconds: 600)
        create(:check, name: "Other account")

        get "/monitors"

        expect(response.body).to include("Alpha", "beta", "Every 10 min", "Not checked yet", "HTTP")
        expect(response.body.index("Alpha")).to be < response.body.index("beta")
        expect(response.body).not_to include("Other account")
        expect(response.body).to include('aria-current="page"')
      end

      it "paginates 25 per page" do
        create_list(:check, 26, account: account)

        get "/monitors"
        expect(response.body.scan('<tr id="check_').size).to eq(25)
        expect(response.body).to include("ui-pagination")

        get "/monitors", params: { page: 2 }
        expect(response.body.scan('<tr id="check_').size).to eq(1)
      end
    end

    describe "GET /monitors/new" do
      it "shows the form" do
        get "/monitors/new", params: { kind: "http" }

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("New monitor", "HTTP(S)", "Create monitor", "5 minutes")
        expect(response.body).not_to include("Danger zone")
      end
    end

    describe "GET /monitors with filters (spec 009)" do
      it "filters, sorts and shows uptime and response time" do
        down = create(:check, account: account, name: "API down", status: "down", last_response_time_ms: 1200)
        create(:check, account: account, name: "API up", status: "up", last_response_time_ms: 182)
        create(:check, account: account, name: "Blog", status: "down")

        get "/monitors", params: { q: "api", status: "down", sort: "status" }

        page = Capybara.string(response.body)
        expect(page).to have_css("turbo-frame#checks_list[data-turbo-action='advance']")
        expect(page).to have_css("tr#check_#{down.id}")
        expect(page).to have_css("tbody tr", count: 1)
        expect(page).to have_text("1.2 s")
        expect(page).to have_css("td.text-up", text: "100%")
        expect(page).to have_field("q", with: "api")
        expect(page).to have_select("status", selected: "Down")
        expect(page).to have_select("sort", selected: "Status (down first)")
        expect(page).to have_link("Clear filters")
      end

      it "shows No monitors match when filters find nothing" do
        create(:check, account: account, name: "Shop")

        get "/monitors", params: { q: "zzz" }

        expect(response.body).to include("No monitors match")
        expect(response.body).not_to include("No monitors yet")
      end

      it "shows the row menu with pause and the delete modal" do
        check = create(:check, account: account, status: "up")

        get "/monitors"

        page = Capybara.string(response.body)
        expect(page).to have_css("form[action='/monitors/#{check.id}/pause'] input[name='return_to'][value='/monitors']", visible: :all)
        expect(page).to have_css("dialog#delete-check-#{check.id}", visible: :all)
        expect(page).to have_css("[data-controller='checks--bulk-select']")
      end

      it "runs the same number of queries for 3 and 30 monitors" do
        create_list(:check, 3, account: account)
        get "/monitors"
        few = count_queries { get "/monitors" }

        create_list(:check, 27, account: account) { |check, i| create(:incident, :resolved, check: check) if i.even? }
        many = count_queries { get "/monitors" }

        expect(many).to eq(few)
      end
    end

    describe "check types (spec 011)" do
      it "shows the type picker without a kind, or with an unknown one" do
        [ {}, { kind: "ftp" } ].each do |query|
          get "/monitors/new", params: query

          page = Capybara.string(response.body)
          expect(response).to have_http_status(:ok)
          expect(page).to have_link(href: "/monitors/new?kind=http")
          expect(page).to have_link(href: "/monitors/new?kind=keyword")
          expect(page).to have_no_button("Create monitor")
        end
      end

      it "shows the keyword form" do
        get "/monitors/new", params: { kind: "keyword" }

        page = Capybara.string(response.body)
        expect(page).to have_field("check[kind]", type: :hidden, with: "keyword")
        expect(page).to have_field("check[settings][keyword]")
        expect(page).to have_checked_field("Keyword is missing")
        expect(page).to have_field("Case sensitive", type: :checkbox)
        expect(page).to have_link("Change type", href: "/monitors/new")
        expect(response.body).not_to include("More types are coming.")
      end

      it "creates a keyword monitor and drops unknown settings" do
        post "/monitors", params: { check: valid_params[:check].merge(
          kind: "keyword", settings: { keyword: " Welcome ", keyword_mode: "absent", case_sensitive: "1", other: "x" }
        ) }

        check = account.checks.last
        expect(response).to redirect_to("/monitors/#{check.id}")
        expect(check).to have_attributes(kind: "keyword")
        expect(check.settings).to eq("keyword" => "Welcome", "keyword_mode" => "absent", "case_sensitive" => true)
      end

      it "shows a missing keyword next to the field with 422" do
        post "/monitors", params: { check: valid_params[:check].merge(kind: "keyword", settings: { keyword: "" }) }

        page = Capybara.string(response.body)
        expect(response).to have_http_status(:unprocessable_content)
        expect(page).to have_css("p#check_settings_keyword_error", text: "can't be blank")
        expect(Check.count).to eq(0)
      end

      it "answers an unknown kind with 422 and the picker" do
        post "/monitors", params: { check: valid_params[:check].merge(kind: "ftp") }

        expect(response).to have_http_status(:unprocessable_content)
        expect(Capybara.string(response.body)).to have_link(href: "/monitors/new?kind=keyword")
        expect(Check.count).to eq(0)
      end

      it "ignores kind on update and shows the type as text" do
        check = create(:check, account: account)

        get "/monitors/#{check.id}/edit"
        page = Capybara.string(response.body)
        expect(page).to have_text("The type cannot be changed after the monitor is created.")
        expect(page).to have_no_field("check[kind]", type: :hidden)

        patch "/monitors/#{check.id}", params: { check: { kind: "keyword", name: "Renamed" } }

        expect(check.reload).to have_attributes(kind: "http", name: "Renamed")
      end
    end

    describe "ping monitors (spec 012)" do
      it "shows the Host field" do
        get "/monitors/new", params: { kind: "ping" }

        page = Capybara.string(response.body)
        expect(page).to have_field("Host", type: "text")
        expect(page).to have_text("A domain name or IP address, without http://")
        expect(page).to have_text("5 seconds is enough for most servers.")
      end

      it "creates a ping monitor named after the host" do
        post "/monitors", params: { check: valid_params[:check].merge(kind: "ping", target: " example.com ") }

        check = account.checks.last
        expect(check).to have_attributes(kind: "ping", target: "example.com", name: "example.com")

        get "/monitors/#{check.id}"
        page = Capybara.string(response.body)
        expect(page).to have_no_link("example.com")
        expect(page).to have_css("span", text: "example.com")
      end

      it "refuses an invalid host with 422" do
        post "/monitors", params: { check: valid_params[:check].merge(kind: "ping", target: "https://example.com") }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("must be a host name or IP, without http://")
        expect(Check.count).to eq(0)
      end
    end

    describe "port monitors (spec 013)" do
      it "creates with a preset, ignoring a tampered port, and shows host:port" do
        post "/monitors", params: { check: valid_params[:check].merge(kind: "port", target: "mail.example.com",
                                                                       settings: { preset: "ssh", port: "23" }) }

        check = account.checks.last
        expect(check).to have_attributes(kind: "port", name: "mail.example.com:22", settings: { "preset" => "ssh", "port" => 22 })

        get "/monitors"
        expect(response.body).to include("mail.example.com:22")
      end

      it "creates with a custom port and shows IPv6 in brackets" do
        post "/monitors", params: { check: valid_params[:check].merge(kind: "port", target: "2606:2800:220:1:248:1893:25c8:1946",
                                                                       settings: { preset: "custom", port: "8443" }) }

        expect(account.checks.last.display_target).to eq("[2606:2800:220:1:248:1893:25c8:1946]:8443")
      end

      it "refuses a custom port out of range with 422" do
        post "/monitors", params: { check: valid_params[:check].merge(kind: "port", target: "example.com",
                                                                       settings: { preset: "custom", port: "70000" }) }

        page = Capybara.string(response.body)
        expect(response).to have_http_status(:unprocessable_content)
        expect(page).to have_css("p#check_settings_port_error")
        expect(page).to have_css("[data-checks--port-preset-target='custom']:not(.hidden)", visible: :all)
      end
    end

    describe "heartbeat monitors (spec 014)" do
      it "shows the heartbeat form without target or timeout" do
        get "/monitors/new", params: { kind: "heartbeat" }

        page = Capybara.string(response.body)
        expect(page).to have_no_field("check[target]")
        expect(page).to have_no_field("check[timeout_seconds]")
        expect(page).to have_select("Expected every")
        expect(page).to have_select("Grace period", selected: "5 minutes")
      end

      it "creates a heartbeat waiting for its first ping" do
        post "/monitors", params: { check: { kind: "heartbeat", name: "Nightly backup", interval_seconds: 30,
                                             settings: { grace_seconds: 60 } } }

        check = account.checks.last
        expect(response).to redirect_to("/monitors/#{check.id}")
        expect(check).to have_attributes(kind: "heartbeat", target: nil, next_check_at: nil, status: "pending",
                                         settings: { "grace_seconds" => 60 })
        expect(check.heartbeat_token).to match(/\A[A-Za-z0-9_-]{32}\z/)

        get "/monitors/#{check.id}"
        page = Capybara.string(response.body)
        expect(page).to have_field(with: check.heartbeat_url, type: "text")
        expect(page).to have_text("curl -fsS --retry 3 #{check.heartbeat_url}")
        expect(page).to have_no_css("turbo-frame#response_time")

        get "/monitors/#{check.id}/edit"
        expect(Capybara.string(response.body)).to have_button("Regenerate URL")
      end

      it "requires a name" do
        post "/monitors", params: { check: { kind: "heartbeat", name: "", interval_seconds: 300 } }

        expect(response).to have_http_status(:unprocessable_content)
        expect(Check.count).to eq(0)
      end

      it "resumes a paused heartbeat waiting for a ping" do
        check = create(:check, :heartbeat, account: account, status: "up", next_check_at: 1.minute.from_now)
        Monitoring::PauseCheck.new(check).call

        delete "/monitors/#{check.id}/pause"

        expect(check.reload).to have_attributes(status: "pending", next_check_at: nil)
      end
    end

    describe "advanced settings (spec 016)" do
      let(:advanced) do
        { settings: { http_method: "POST", up_status_codes: "200-299,401", follow_redirects: "0", slow_threshold_ms: "2000" },
          secret: { headers: [ { name: "", value: "" }, { name: "Content-Type", value: "application/json" } ], body: '{"ping":1}',
                    auth_username: "ops", auth_password: "hunter2" } }
      end

      it "saves the settings and encrypted secrets, and filters secrets from the logged params" do
        post "/monitors", params: { check: valid_params[:check].merge(advanced) }

        check = account.checks.last
        expect(check.settings).to eq("http_method" => "POST", "up_status_codes" => "200-299, 401", "follow_redirects" => false,
                                     "slow_threshold_ms" => 2000)
        expect(check.typed_secrets).to have_attributes(headers: [ { "name" => "Content-Type", "value" => "application/json" } ],
                                                       body: '{"ping":1}', basic_auth: %w[ops hunter2])
        expect(request.filtered_parameters.dig("check", "secret")).to eq("[FILTERED]")
      end

      it "keeps the password when it is left blank, and removing every header row clears them" do
        check = create(:check, account: account, secret: { headers: [ { name: "X-A", value: "1" } ], auth_username: "ops", auth_password: "hunter2" })

        patch "/monitors/#{check.id}", params: { check: { secret: { headers: [ { name: "" } ], auth_username: "ops", auth_password: "" } } }

        expect(check.reload.typed_secrets).to have_attributes(headers: [], basic_auth: %w[ops hunter2])
      end

      it "shows errors in the open card, and never renders the stored password" do
        check = create(:check, account: account, secret: { auth_username: "ops", auth_password: "hunter2" })
        get "/monitors/#{check.id}/edit"
        expect(response.body).not_to include("hunter2")
        expect(response.body).to include("POST").and include("GET, basic auth, codes 200-399, follow redirects")

        patch "/monitors/#{check.id}", params: { check: { settings: { up_status_codes: "abc" }, secret: { headers: [ { name: "Host", value: "x" } ] } } }

        expect(response).to have_http_status(:unprocessable_content)
        page = Capybara.string(response.body)
        expect(page).to have_css("details[open]")
        expect(page).to have_text("cannot set the Host header")
        expect(page).to have_text("has an invalid part: abc")
      end

      it "shows the method badge on the monitor page when it is not GET" do
        check = create(:check, account: account, settings: { http_method: "POST" })

        get "/monitors/#{check.id}"

        expect(Capybara.string(response.body)).to have_css("span", text: /\APOST\z/)
      end
    end

    describe "expiry reminders (spec 015)" do
      it "saves the toggles" do
        post "/monitors", params: { check: valid_params[:check].merge(ssl_expiry_reminders: "0", domain_expiry_reminders: "1") }

        expect(account.checks.last).to have_attributes(ssl_expiry_reminders: false, domain_expiry_reminders: true)
      end

      it "shows each toggle only where it applies" do
        https = create(:check, account: account, target: "https://shop.example.com/")
        plain = create(:check, account: account, target: "http://shop.example.com/")
        ip = create(:check, account: account, kind: "ping", target: "93.184.215.14")
        heartbeat = create(:check, :heartbeat, account: account)

        toggles = ->(check) do
          get "/monitors/#{check.id}/edit"
          page = Capybara.string(response.body)
          %w[ssl_expiry_reminders domain_expiry_reminders].select { page.has_field?("check[#{it}]", type: "checkbox") }
        end

        expect(toggles.call(https)).to eq(%w[ssl_expiry_reminders domain_expiry_reminders])
        expect(toggles.call(plain)).to eq(%w[domain_expiry_reminders])
        expect(toggles.call(ip)).to eq([])
        expect(toggles.call(heartbeat)).to eq([])
      end

      it "shows the SSL and domain cards on the monitor page" do
        check = create(:check, account: account, target: "https://shop.example.com/", ssl_expires_at: 54.days.from_now,
                               ssl_issuer: "Let's Encrypt", domain_lookup_status: "unsupported_tld")

        get "/monitors/#{check.id}"

        expect(response.body).to include("SSL certificate", "Expires in 5", "Let&#39;s Encrypt", "does not offer RDAP lookups")
      end
    end

    describe "alert channels" do
      let(:own_channel) { Alerting::EnsureEmailChannel.new(user.memberships.sole).call }
      let(:teammate_channel) { create(:alert_channel, membership: create(:membership, account: account)) }
      let(:foreign_channel) { create(:alert_channel) }

      it "shows the Notify card with the own channel checked on new" do
        own_channel
        teammate_channel

        get "/monitors/new", params: { kind: "http" }

        expect(response.body).to include("Notify", "Email: #{user.email}", "Email: #{teammate_channel.email_address}",
                                         "Alerts are sent when the monitor goes down and when it is back up.")
        expect(Capybara.string(response.body)).to have_checked_field("check_alert_channel_#{own_channel.id}")
      end

      it "shows the empty text without channels" do
        get "/monitors/new", params: { kind: "http" }

        expect(response.body).to include("No alert contacts yet.")
      end

      it "saves the chosen channels on create and ignores foreign ids" do
        ids = [ "", teammate_channel.id.to_s, foreign_channel.id.to_s ]
        post "/monitors", params: valid_params.deep_merge(check: { alert_channel_ids: ids })

        expect(account.checks.sole.alert_channels).to eq([ teammate_channel ])
      end

      it "attaches the own channel when the field is absent" do
        own_channel
        post "/monitors", params: valid_params

        expect(account.checks.sole.alert_channels).to eq([ own_channel ])
      end

      it "saves nothing when every box is unchecked" do
        own_channel
        post "/monitors", params: valid_params.deep_merge(check: { alert_channel_ids: [ "" ] })

        expect(account.checks.sole.alert_channels).to be_empty
      end

      it "keeps the chosen boxes after a validation error" do
        post "/monitors", params: { check: { target: "not a url", alert_channel_ids: [ "", teammate_channel.id.to_s ] } }

        expect(response).to have_http_status(:unprocessable_content)
        expect(Capybara.string(response.body)).to have_checked_field("check_alert_channel_#{teammate_channel.id}")
      end

      it "updates the channels, ignores foreign ids, and leaves them alone when the field is absent" do
        check = create(:check, account: account)
        CheckAlertChannel.create!(check: check, alert_channel: own_channel)

        patch "/monitors/#{check.id}", params: { check: { name: "Shop", alert_channel_ids: [ "", teammate_channel.id, foreign_channel.id ] } }
        expect(check.reload.alert_channels).to eq([ teammate_channel ])

        patch "/monitors/#{check.id}", params: { check: { name: "Shop 2" } }
        expect(check.reload.alert_channels).to eq([ teammate_channel ])

        get "/monitors/#{check.id}/edit"
        expect(Capybara.string(response.body)).to have_checked_field("check_alert_channel_#{teammate_channel.id}")
      end

      it "does not save channels when the update is invalid" do
        check = create(:check, account: account)

        patch "/monitors/#{check.id}", params: { check: { target: "nope", alert_channel_ids: [ teammate_channel.id ] } }

        expect(response).to have_http_status(:unprocessable_content)
        expect(check.reload.alert_channels).to be_empty
      end
    end

    describe "POST /monitors" do
      it "creates a pending monitor named after the host" do
        expect { post "/monitors", params: valid_params }.to change(account.checks, :count).by(1)

        check = account.checks.last
        expect(check).to have_attributes(name: "example.com", status: "pending", interval_seconds: 60, timeout_seconds: 10)
        expect(check.next_check_at).to be <= 60.seconds.from_now
        expect(response).to redirect_to("/monitors/#{check.id}")
        expect(response).to have_http_status(:see_other)
        expect(flash[:notice]).to eq("Monitor created.")
      end

      it "returns 422 with field errors for invalid input" do
        post "/monitors", params: { check: { target: "example.com", interval_seconds: 30, timeout_seconds: 60 } }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("must start with http:// or https://", "must be shorter than the check interval")
        expect(Check.count).to eq(0)
      end

      it "ignores status and scheduling params" do
        post "/monitors", params: { check: valid_params[:check].merge(kind: "http", status: "up", next_check_at: 1.year.from_now) }

        check = account.checks.last
        expect([ check.kind, check.status ]).to eq(%w[http pending])
        expect(check.next_check_at).to be < 1.day.from_now
      end
    end

    describe "GET /monitors/:id" do
      let(:now) { Time.utc(2026, 12, 9, 12, 7) }
      let(:check) do
        create(:check, account: account, name: "Shop", target: "https://shop.example.com/", status: "up",
                       created_at: now - 40.days, status_changed_at: now - (3.hours + 12.minutes), last_checked_at: now - 20.seconds)
      end

      around { |example| travel_to(now) { example.run } }

      before do
        create(:incident, check: check, started_at: now - 2.days, resolved_at: now - 2.days + 864, resolution: "recovered",
                          cause_code: "unexpected_status", status_code: 503)
        CheckResult.insert!({ check_id: check.id, checked_at: now - 3.minutes, passed: true, response_time_ms: 182 })
      end

      it "shows status, uptime boxes, the 30 day bar, the chart and the latest incidents" do
        get "/monitors/#{check.id}"

        expect(response).to have_http_status(:ok)
        page = Capybara.string(response.body)
        expect(page).to have_css("h1", text: "Shop")
        expect(page).to have_text("for 3h 12m")
        expect(page).to have_text("Last check 20s ago")
        expect(page).to have_css("a[href='https://shop.example.com/'][target='_blank'][rel='noopener noreferrer nofollow']")
        expect(page).to have_css("a[href='/monitors/#{check.id}/edit']", text: "Edit")
        expect(page).to have_css("p.text-up", text: "100%", count: 1)
        expect(page).to have_css("p.text-warn", text: "99.857%")
        expect(page).to have_text("1 incident")
        expect(page).to have_css("div[role='img'] span", count: 30)
        expect(page).to have_css("turbo-frame#response_time[data-turbo-action='advance'] svg[aria-label='Response time, average 182 ms']")
        expect(page).to have_css("a[aria-current='page'][href='/monitors/#{check.id}?range=24h']")
        expect(page).to have_link("HTTP 503", href: "/incidents/#{check.incidents.sole.id}")
        expect(page).to have_link("View all", href: "/incidents?check_id=#{check.id}")
        expect(page).to have_css("[data-controller='ui--auto-refresh'][data-ui--auto-refresh-interval-value='60']")
        expect(response.body).to include('name="turbo-refresh-method" content="morph"')
      end

      %w[7d 30d].each do |range|
        it "shows the #{range} range with its note" do
          get "/monitors/#{check.id}", params: { range: range }

          expect(response.body).to include(range == "7d" ? "Grouped by hour (UTC)" : "Grouped by day (UTC)")
          expect(Capybara.string(response.body)).to have_css("a[aria-current='page'][href='/monitors/#{check.id}?range=#{range}']")
        end
      end

      it "falls back to 24 hours for an unknown range" do
        get "/monitors/#{check.id}", params: { range: "junk" }

        expect(Capybara.string(response.body)).to have_css("a[aria-current='page'][href='/monitors/#{check.id}?range=24h']")
      end

      it "renders only the chart frame for a frame request" do
        get "/monitors/#{check.id}", params: { range: "7d" }, headers: { "Turbo-Frame" => "response_time" }

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("<turbo-frame", "Grouped by hour (UTC)")
        expect(response.body).not_to include("<html", "Last 30 days", "Latest incidents")
      end

      it "shows empty states for a new monitor" do
        fresh = create(:check, account: account, created_at: now - 10.seconds)

        get "/monitors/#{fresh.id}"

        expect(response.body).to include("Never checked", "No incidents. Nice.", "No data")
        expect(Capybara.string(response.body)).to have_css("p.text-up", text: "100%", count: 4)
      end

      it "returns 404 for another account's monitor" do
        get "/monitors/#{other_check.id}"

        expect(response).to have_http_status(:not_found)
      end
    end

    describe "GET /monitors/:id/edit" do
      it "shows the form with the danger zone" do
        check = create(:check, account: account, name: "Shop")

        get "/monitors/#{check.id}/edit"

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Save changes", "Danger zone", "delete-check-modal", "Delete Shop? Its history will be removed.")
      end

      it "returns 404 for another account's monitor" do
        get "/monitors/#{other_check.id}/edit"

        expect(response).to have_http_status(:not_found)
      end
    end

    describe "PATCH /monitors/:id" do
      let(:check) { create(:check, account: account, name: "Shop", interval_seconds: 3600, next_check_at: 50.minutes.from_now) }

      it "updates and reschedules for a shorter interval" do
        freeze_time do
          patch "/monitors/#{check.id}", params: { check: { name: "Store", interval_seconds: 60, timeout_seconds: 10 } }

          expect(check.reload).to have_attributes(name: "Store", interval_seconds: 60)
          expect(check.next_check_at).to eq(1.minute.from_now)
          expect(response).to redirect_to("/monitors/#{check.id}")
          expect(flash[:notice]).to eq("Monitor updated.")
        end
      end

      it "does not reschedule when the interval is unchanged" do
        original = check.next_check_at

        patch "/monitors/#{check.id}", params: { check: { name: "Store" } }

        expect(check.reload.next_check_at).to be_within(1.second).of(original)
      end

      it "returns 422 for invalid input" do
        patch "/monitors/#{check.id}", params: { check: { target: "http://localhost" } }

        expect(response).to have_http_status(:unprocessable_content)
        expect(check.reload.target).not_to eq("http://localhost")
      end

      it "returns 404 for another account's monitor" do
        patch "/monitors/#{other_check.id}", params: { check: { name: "Hacked" } }

        expect(response).to have_http_status(:not_found)
        expect(other_check.reload.name).not_to eq("Hacked")
      end
    end

    describe "DELETE /monitors/:id" do
      it "deletes the monitor" do
        check = create(:check, account: account)

        expect { delete "/monitors/#{check.id}" }.to change(Check, :count).by(-1)
        expect(response).to redirect_to("/monitors")
        expect(flash[:notice]).to eq("Monitor deleted.")
      end

      it "returns 404 for another account's monitor" do
        other_check

        expect { delete "/monitors/#{other_check.id}" }.not_to change(Check, :count)
        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "groups and tags (spec 025)" do
    let(:user) { create(:user, :with_account) }
    let(:account) { user.accounts.sole }

    before { sign_in user }

    it "saves a group and tags from the form" do
      group = create(:check_group, account: account)
      check = create(:check, account: account)

      patch "/monitors/#{check.id}", params: { check: { check_group_id: group.id, tag_names: "eu, critical" } }

      expect(check.reload.check_group).to eq(group)
      expect(check.tags.map(&:name)).to contain_exactly("eu", "critical")
    end

    it "rejects another account's group" do
      check = create(:check, account: account)

      patch "/monitors/#{check.id}", params: { check: { check_group_id: create(:check_group).id } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(check.reload.check_group_id).to be_nil
    end

    it "shows groups and tags on rows, filters by them, and groups the list without extra queries per monitor" do
      group = create(:check_group, account: account, name: "Payments")
      create(:check, account: account, name: "api", check_group: group, tag_names: "eu")
      create(:check, account: account, name: "web")

      get "/monitors", params: { group_by: "group" }
      expect(response.body).to include("Payments").and include("No group").and include("data-testid=\"group-header\"")

      get "/monitors", params: { tag_id: account.tags.sole.id }
      expect(response.body).to include("api").and not_include(">web<")

      few = count_queries { get "/monitors", params: { group_by: "group" } }
      3.times { |n| create(:check, account: account, name: "m#{n}", check_group: group, tag_names: "t#{n}") }
      expect(count_queries { get "/monitors", params: { group_by: "group" } }).to eq(few)
    end

    it "turns grouping off over 500 monitors" do
      stub_const("Dashboard::ChecksController::GROUPED_LIMIT", 1)
      create_list(:check, 2, account: account)

      get "/monitors", params: { group_by: "group" }

      expect(response.body).to include("Too many monitors to group. Use filters.")
    end
  end
end
