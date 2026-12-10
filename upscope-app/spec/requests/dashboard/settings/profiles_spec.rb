require "rails_helper"

RSpec.describe "Settings: profile", type: :request do
  let(:user) { create(:user, :with_account, name: "Ana") }

  before { sign_in user }

  it "shows the settings menu and saves name and timezone" do
    get "/settings"
    expect(response).to redirect_to("/settings/profile")

    get "/settings/profile"
    expect(response.body).to include("Profile").and include("Security").and include("Workspace")

    patch "/settings/profile", params: { section: "profile", user: { name: "Ana B", timezone: "Asia/Kolkata" } }
    expect(user.reload).to have_attributes(name: "Ana B", timezone: "Asia/Kolkata")

    patch "/settings/profile", params: { section: "profile", user: { name: "", timezone: "Nowhere/City" } }
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "changes the email only after the link to the new address is opened" do
    patch "/settings/profile", params: { section: "email", user: { email: "new@example.org", current_password: "password123" } }

    expect(flash[:notice]).to eq("Check new@example.org for a confirmation link. Your email changes once you open it.")
    expect(user.reload).to have_attributes(email: user.email, unconfirmed_email: "new@example.org")
    expect(ActionMailer::Base.deliveries.last.to).to eq([ "new@example.org" ])

    patch "/settings/profile", params: { section: "cancel_email" }
    expect(user.reload.unconfirmed_email).to be_nil
  end

  it "refuses a taken email or a wrong password" do
    create(:user, email: "taken@example.org")

    patch "/settings/profile", params: { section: "email", user: { email: "taken@example.org", current_password: "password123" } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("already been taken")

    patch "/settings/profile", params: { section: "email", user: { email: "x@example.org", current_password: "nope" } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(user.reload.unconfirmed_email).to be_nil
  end

  it "hides the workspace page from members" do
    member = create(:membership, account: user.accounts.sole, role: "member")
    sign_in member.user

    get "/settings/profile"
    expect(response.body).not_to include("/settings/workspace")
    get "/settings/workspace"
    expect(flash[:alert]).to eq("You do not have access to that.")
  end
end
