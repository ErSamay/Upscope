require "rails_helper"

RSpec.describe "Admin jobs dashboard", type: :request do
  it "redirects to admin login without an admin session" do
    get "/admin/jobs"

    expect(response).to redirect_to("/admin/login")
  end

  it "does not open for an app user" do
    sign_in create(:user, :with_account)
    get "/admin/jobs"

    expect(response).to redirect_to("/admin/login")
  end

  it "lets an admin into the engine" do
    # Mission Control needs a real queue backend (Solid Queue). Tests use the :test adapter (spec 005),
    # so the engine's own action is replaced here. This proves the admin login gate, not the dashboard.
    allow_any_instance_of(MissionControl::Jobs::ApplicationController)
      .to receive(:process_action) { |controller| controller.head(:ok) }
    admin = AdminUser.create!(email: "ops@example.com", password: "password123", password_confirmation: "password123")
    sign_in admin, scope: :admin_user

    get "/admin/jobs"

    expect(response).to have_http_status(:ok)
  end
end
