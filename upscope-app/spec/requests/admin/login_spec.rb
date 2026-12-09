require "rails_helper"

# Spec 002: adding User and its Devise settings must not break admin login.
RSpec.describe "Admin login", type: :request do
  let!(:admin) { AdminUser.create!(email: "admin@example.com", password: "password123", password_confirmation: "password123") }

  it "shows the admin login page" do
    get "/admin/login"

    expect(response).to have_http_status(:ok)
  end

  it "logs an admin in without email confirmation" do
    post "/admin/login", params: { admin_user: { email: admin.email, password: "password123" } }

    expect(response).to redirect_to("/admin")
    follow_redirect!
    expect(response).to have_http_status(:ok)
  end

  it "does not let an app user into the admin" do
    sign_in create(:user, :with_account)
    get "/admin"

    expect(response).to redirect_to("/admin/login")
  end
end
