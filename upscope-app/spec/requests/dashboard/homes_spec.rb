require "rails_helper"

RSpec.describe "Dashboard home", type: :request do
  it "redirects a logged-out visitor to /login" do
    get "/"

    expect(response).to redirect_to("/login")
    expect(response).to have_http_status(:found)
  end

  it "shows the app shell and the empty state" do
    sign_in create(:user, :with_account, name: "Jane Doe")
    get "/"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Welcome to Upscope, Jane Doe")
    expect(response.body).to include('data-testid="sidebar"')
    expect(response.body).to include("<h1", "Dashboard")
    expect(response.body).to include("<title>Dashboard · Upscope</title>")
  end

  describe "overview (spec 010)" do
    let(:user) { create(:user, :with_account) }
    let(:account) { user.accounts.sole }

    before { sign_in user }

    def count_queries(&block)
      count = 0
      counter = ->(*, payload) { count += 1 unless payload[:name] == "SCHEMA" || payload[:sql].start_with?("SAVEPOINT", "RELEASE") }
      ActiveSupport::Notifications.subscribed(counter, "sql.active_record", &block)
      count
    end

    it "shows the New monitor button in the empty state" do
      get "/"

      page = Capybara.string(response.body)
      expect(page).to have_link("New monitor", href: "/monitors/new", count: 2)
    end

    it "shows tiles, down right now, the 24h card and latest incidents" do
      create(:check, account: account, status: "up")
      down = create(:check, account: account, name: "API", status: "down", status_changed_at: 12.minutes.ago)
      incident = create(:incident, check: down, cause_code: "timeout", started_at: 12.minutes.ago)

      get "/"

      page = Capybara.string(response.body)
      expect(page).to have_css("a[href='/monitors?status=up'] span.text-up", text: "1")
      expect(page).to have_css("a.border-l-down[href='/monitors?status=down']", text: "1")
      expect(page).to have_text("Down right now")
      expect(page).to have_link("API", href: "/monitors/#{down.id}")
      expect(page).to have_text("for 12m")
      expect(page).to have_text("Last 24 hours")
      expect(page).to have_link("API", href: "/incidents/#{incident.id}")
      expect(page).to have_css("turbo-cable-stream-source", visible: :all)
      expect(page).to have_css("[data-controller='ui--auto-refresh']")
      expect(response.body).to include('name="turbo-refresh-method" content="morph"')
    end

    it "runs the same number of queries for 3 and 30 monitors" do
      checks = create_list(:check, 3, account: account, status: "down", status_changed_at: 1.hour.ago)
      create(:incident, check: checks.first)
      get "/"
      few = count_queries { get "/" }

      more = create_list(:check, 27, account: account, status: "up", created_at: 2.days.ago)
      more.first(5).each { |check| create(:incident, :resolved, check: check) }
      create(:check_pause, check: more.last, started_at: 3.hours.ago, ended_at: 2.hours.ago)
      many = count_queries { get "/" }

      expect(many).to eq(few)
    end
  end

  it "signs out a user without a membership" do
    sign_in create(:user)
    get "/"

    expect(response).to redirect_to("/login")
    expect(flash[:alert]).to eq("Your user is not part of any workspace. Please contact support.")
    get "/"
    expect(response).to redirect_to("/login")
  end

  it "uses the oldest membership" do
    user = create(:user, :with_account)
    oldest = user.memberships.sole
    travel 1.minute do
      create(:membership, user: user, account: create(:account, name: "Newer"), role: "member")
    end
    sign_in user
    seen = nil
    allow_any_instance_of(Dashboard::HomesController).to receive(:show).and_wrap_original do |original|
      seen = [ Current.user, Current.account, Current.membership ]
      original.call
    end

    get "/"

    expect(seen).to eq([ user, oldest.account, oldest ])
    expect(Current.account).to be_nil
  end

  it "runs the action in the user's time zone" do
    sign_in create(:user, :with_account, timezone: "Asia/Kolkata")
    zone_in_action = nil
    allow_any_instance_of(Dashboard::HomesController).to receive(:show).and_wrap_original do |original|
      zone_in_action = Time.zone.name
      original.call
    end

    get "/"

    expect(zone_in_action).to eq("Asia/Kolkata")
  end

  it "signs out a notify-only member who still has a session" do
    user = create(:user)
    create(:membership, user: user, role: "notify_only")
    sign_in user

    get "/"

    expect(response).to redirect_to("/login")
  end
end
