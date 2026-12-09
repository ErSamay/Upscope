require "rails_helper"

RSpec.describe "Email confirmation", type: :request do
  let(:user) { create(:user, :unconfirmed) }

  it "confirms with a valid token" do
    get "/confirmation", params: { confirmation_token: user.confirmation_token }

    expect(response).to redirect_to("/login")
    expect(flash[:notice]).to eq("Your email is confirmed. You can log in now.")
    expect(user.reload).to be_confirmed
  end

  it "shows an error for an expired token" do
    token = user.confirmation_token

    travel_to 4.days.from_now do
      get "/confirmation", params: { confirmation_token: token }
    end

    # Devise 5.0.4 renders this page with 200 (see the TODO in Devise::ConfirmationsController#show).
    expect(response.body).to include("Confirmation link expired. Request a new one.")
    expect(user.reload).not_to be_confirmed
  end

  it "says so when the link is used twice" do
    token = user.confirmation_token
    get "/confirmation", params: { confirmation_token: token }

    get "/confirmation", params: { confirmation_token: token }

    expect(response.body).to include("Your email is already confirmed. Please log in.")
  end
end
