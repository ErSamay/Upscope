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
