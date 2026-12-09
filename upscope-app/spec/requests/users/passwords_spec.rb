require "rails_helper"

RSpec.describe "Password reset", type: :request do
  let(:user) { create(:user, email: "jane@example.com") }
  let(:notice) { "If that email has an account, you will get a reset link in a few minutes." }

  it "shows the same notice for a known and an unknown email" do
    post "/password", params: { user: { email: user.email } }
    known = [ response.location, flash[:notice] ]

    post "/password", params: { user: { email: "nobody@example.com" } }
    unknown = [ response.location, flash[:notice] ]

    expect(known).to eq(unknown)
    expect(flash[:notice]).to eq(notice)
  end

  it "changes the password with a valid token and logs the user in" do
    token = user.send_reset_password_instructions

    patch "/password", params: {
      user: { reset_password_token: token, password: "new-password-1", password_confirmation: "new-password-1" }
    }

    expect(response).to redirect_to("/")
    expect(user.reload.valid_password?("new-password-1")).to be(true)
  end

  it "rejects a used token" do
    token = user.send_reset_password_instructions
    params = { user: { reset_password_token: token, password: "new-password-1", password_confirmation: "new-password-1" } }
    patch "/password", params: params
    delete "/logout"

    patch "/password", params: params

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Reset link is invalid or expired.")
  end
end
