require "rails_helper"

RSpec.describe "Settings: security", type: :request do
  let(:user) { create(:user, :with_account) }

  it "changes the password and logs out other sessions" do
    other = open_session
    other.post "/login", params: { user: { email: user.email, password: "password123" } }
    other.get "/monitors"
    expect(other.response).to have_http_status(:ok)

    sign_in user
    patch "/settings/password", params: { user: { current_password: "password123", password: "newpass1234", password_confirmation: "newpass1234" } }
    expect(flash[:notice]).to eq("Password changed. Other sessions are logged out.")
    get "/monitors"
    expect(response).to have_http_status(:ok)

    other.get "/monitors"
    # Not redirect_to: that matcher always checks the main session's response.
    expect(other.response).to have_http_status(:found)
    expect(other.response.location).to end_with("/login")
  end

  it "shows an error for a wrong current password" do
    sign_in user

    patch "/settings/password", params: { user: { current_password: "nope", password: "newpass1234", password_confirmation: "newpass1234" } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(user.reload.valid_password?("password123")).to be(true)
  end

  it "sets up 2FA with the secret kept in the session, shows backup codes, and turns it off" do
    sign_in user
    get "/settings/two_factor/new"
    secret = response.body[%r{data-testid="otp-secret">([A-Z2-7]+)<}, 1]
    expect(secret).to be_present
    expect(user.reload.otp_secret).to be_nil

    post "/settings/two_factor", params: { code: "000000" }
    expect(response).to have_http_status(:unprocessable_content)

    post "/settings/two_factor", params: { code: ROTP::TOTP.new(secret).now }
    expect(response.headers["Cache-Control"]).to include("no-store")
    expect(response.body.scan(%r{<li class="rounded-md bg-surface-raised px-3 py-2">\h{10}</li>}).size).to eq(10)
    expect(user.reload.otp_required_for_login).to be(true)

    post "/settings/backup_codes", params: { password: "password123" }
    expect(response.body).to include("Your backup codes")

    travel 31.seconds do
      delete "/settings/two_factor", params: { password: "password123", code: user.reload.current_otp }
    end
    expect(user.reload.otp_required_for_login).to be(false)
  end

  it "asks for a password before deleting the user, then emails a link" do
    sign_in user

    post "/settings/user_deletion", params: { password: "nope" }
    expect(flash[:alert]).to eq("The password is not correct.")

    expect { post "/settings/user_deletion", params: { password: "password123" } }.to have_enqueued_mail(DeletionMailer, :confirm)
    expect(User.exists?(user.id)).to be(true)
  end
end
