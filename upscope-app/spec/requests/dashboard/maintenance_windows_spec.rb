require "rails_helper"

RSpec.describe "Maintenance windows", type: :request do
  include ActiveJob::TestHelper

  let(:user) { create(:user, :with_account) }
  let(:account) { user.accounts.sole }

  before { sign_in user }

  def params(**attrs)
    { maintenance_window: { name: "DB upgrade", kind: "weekly", starts_on: "2026-12-01", start_time: "23:00", duration_minutes: "180",
                            weekdays: [ "", "0" ], time_zone: "Asia/Kolkata", applies_to_all: "1", enabled: "1" }.merge(attrs) }
  end

  it "shows the empty state and the form" do
    get "/maintenance"
    expect(response.body).to include("Plan downtime without false alarms")

    get "/maintenance/new"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Days of the week")
  end

  it "creates a window, applies windows at once, and lists its schedule and next occurrence" do
    travel_to(Time.utc(2026, 12, 10, 6)) do
      expect { post "/maintenance", params: params }.to change(account.maintenance_windows, :count).by(1)
      expect(response).to redirect_to("/maintenance")
      expect(Maintenance::ApplyWindowsJob).to have_been_enqueued

      get "/maintenance"
      expect(response.body).to include("Every Sunday, 23:00 for 3h, Asia/Kolkata")
      expect(response.body).to include("Next: Sun, Dec 13, 23:00 to 02:00 IST")
      expect(response.body).to include("Scheduled")
    end
  end

  it "shows errors" do
    post "/maintenance", params: params(name: "", weekdays: [ "" ])

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("need at least one day")
  end

  it "takes chosen monitors from the account only" do
    mine = create(:check, account: account)
    post "/maintenance", params: params(applies_to_all: "0", maintenance_window_checks_attributes: { "0" => { check_id: create(:check).id } })
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("must belong to your account")

    post "/maintenance", params: params(applies_to_all: "0", maintenance_window_checks_attributes: { "0" => { check_id: mine.id } })
    expect(account.maintenance_windows.sole.checks).to eq([ mine ])
  end

  it "edits and deletes" do
    window = create(:maintenance_window, account: account)

    patch "/maintenance/#{window.id}", params: { maintenance_window: { name: "Renamed", enabled: "0" } }
    expect(window.reload).to have_attributes(name: "Renamed", enabled: false)

    delete "/maintenance/#{window.id}"
    expect(MaintenanceWindow.exists?(window.id)).to be(false)
  end

  it "returns 404 for another account's window" do
    get "/maintenance/#{create(:maintenance_window).id}/edit"

    expect(response).to have_http_status(:not_found)
  end

  it "shows the maintenance banner on a monitor in a window" do
    check = create(:check, account: account, status: "maintenance")
    window = create(:maintenance_window, account: account, name: "Nightly", kind: "daily", starts_on: Date.current - 1,
                                         start_time: (Time.current - 1.hour).utc.strftime("%H:%M"), duration_minutes: 180)
    create(:check_maintenance, check: check, maintenance_window: window)

    get "/monitors/#{check.id}"

    expect(response.body).to include("In maintenance window &quot;Nightly&quot; until")
  end
end
