require "rails_helper"

RSpec.describe "Log in and out", type: :request do
  let(:user) { create(:user, email: "jane@example.com", password: "password123") }

  def log_in(email: user.email, password: "password123")
    post "/login", params: { user: { email: email, password: password } }
  end

  def page_text
    follow_redirect! while response.redirect?
    response.body
  end

  it "shows the log in page" do
    get "/login"

    expect(response.body).to include("Log in to Upscope")
  end

  it "logs in a confirmed user" do
    log_in

    expect(response).to redirect_to("/")
  end

  it "does not log in an unconfirmed user" do
    user.update!(confirmed_at: nil)
    log_in

    expect(page_text).to include("Please confirm your email first.")
    get "/"
    expect(response).to redirect_to("/login")
  end

  it "shows one message for a wrong password" do
    log_in(password: "wrong-password")

    expect(page_text).to include("Wrong email or password.")
  end

  it "locks the account after 10 failures" do
    10.times { log_in(password: "wrong-password") }

    expect(user.reload).to be_access_locked
    expect(ActionMailer::Base.deliveries.last.subject).to eq("Unlock your Upscope account")
  end

  it "rate limits the 11th log in in 3 minutes" do
    10.times { log_in(password: "wrong-password") }
    log_in

    expect(response).to redirect_to("/login")
    expect(flash[:alert]).to eq("Too many attempts. Please wait a few minutes and try again.")
  end

  it "logs out" do
    sign_in user
    delete "/logout"

    expect(response).to redirect_to("/login")
    expect(flash[:notice]).to eq("You are logged out.")
    get "/"
    expect(response).to redirect_to("/login")
  end

  it "does not log in a notify-only user" do
    create(:membership, user: user, role: "notify_only")
    log_in

    expect(page_text).to include("This user only receives alerts and cannot log in.")
    get "/"
    expect(response).to redirect_to("/login")
  end

  it "redirects a logged-in user away from /login" do
    sign_in user
    get "/login"

    expect(response).to redirect_to("/")
  end
end
