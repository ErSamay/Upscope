require "rails_helper"

RSpec.describe "Log in with 2FA", type: :request do
  let(:user) { create(:user, :with_account, :two_factor) }

  def step_one(password: "password123")
    post "/login", params: { user: { email: user.email, password: password } }
  end

  it "does not sign in after the password, then signs in with a code" do
    step_one
    expect(response).to redirect_to("/login/two_factor")
    get "/monitors"
    expect(response).to redirect_to("/login")

    post "/login/two_factor", params: { code: user.current_otp }
    expect(response).to redirect_to("/monitors") # the page asked for before logging in
    get "/monitors"
    expect(response).to have_http_status(:ok)
  end

  it "rejects the same code twice in one time step" do
    code = user.current_otp
    step_one
    post "/login/two_factor", params: { code: code }
    delete "/logout"

    step_one
    post "/login/two_factor", params: { code: code }
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "accepts a backup code once" do
    codes = user.generate_otp_backup_codes!
    user.save!

    step_one
    post "/login/two_factor", params: { code: codes.first }
    expect(response).to redirect_to("/")
    delete "/logout"

    step_one
    post "/login/two_factor", params: { code: codes.first }
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "sends the visitor back to log in after 5 wrong codes" do
    step_one
    4.times { post "/login/two_factor", params: { code: "000000" } }
    expect(response).to have_http_status(:unprocessable_content)

    post "/login/two_factor", params: { code: "000000" }
    expect(response).to redirect_to("/login")
    expect(flash[:alert]).to eq("Too many attempts. Log in again.")
    post "/login/two_factor", params: { code: user.current_otp }
    expect(response).to redirect_to("/login")
  end

  it "expires the pending step after 5 minutes" do
    step_one
    travel 6.minutes do
      post "/login/two_factor", params: { code: user.current_otp }
    end

    expect(response).to redirect_to("/login")
  end

  it "fails a wrong password the normal way and never reaches step two" do
    step_one(password: "wrong")

    expect(response).not_to redirect_to("/login/two_factor")
    get "/login/two_factor"
    expect(response).to redirect_to("/login")
  end

  it "rate limits the code step" do
    step_one
    11.times { post "/login/two_factor", params: { code: "abc" } }

    expect(response).to redirect_to("/login")
  end
end
