require "rails_helper"

RSpec.describe "Sign up", type: :request do
  let(:valid_params) do
    { user: { name: "Jane Doe", email: "jane@example.com", password: "password123", timezone: "Asia/Kolkata" } }
  end

  it "shows the sign up page" do
    get "/signup"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Create your account")
  end

  it "creates one user, one account and one owner membership" do
    expect { post "/signup", params: valid_params }
      .to change(User, :count).by(1)
      .and change(Account, :count).by(1)
      .and change(Membership, :count).by(1)

    user = User.last
    expect(user.timezone).to eq("Asia/Kolkata")
    expect(user.memberships.sole).to be_owner
    expect(user.accounts.sole.name).to eq("Jane Doe's workspace")
    expect(response).to redirect_to("/login")
    expect(flash[:notice]).to eq("Check your email to confirm your account.")
  end

  it "creates nothing and returns 422 for invalid input" do
    params = { user: { name: "", email: "bad", password: "short" } }

    expect { post "/signup", params: params }
      .to not_change(User, :count).and not_change(Account, :count).and not_change(Membership, :count)
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "writes nothing when the save fails halfway" do
    allow_any_instance_of(Membership).to receive(:save).and_raise(ActiveRecord::RecordNotSaved, "boom")

    post "/signup", params: valid_params

    # Rails maps RecordNotSaved to 422. The user row was inserted first, then rolled back.
    expect(response).to have_http_status(:unprocessable_content)
    expect([ User.count, Account.count, Membership.count ]).to eq([ 0, 0, 0 ])
  end

  it "falls back to UTC for a bad timezone" do
    post "/signup", params: valid_params.deep_merge(user: { timezone: "Mars/Base" })

    expect(User.last.timezone).to eq("Etc/UTC")
    expect(Account.last.timezone).to eq("Etc/UTC")
  end

  it "has no edit, update, destroy or cancel routes" do
    routes = Rails.application.routes
    [ [ "/edit", :get ], [ "/signup", :patch ], [ "/signup", :put ], [ "/signup", :delete ], [ "/cancel", :get ] ].each do |path, verb|
      expect { routes.recognize_path(path, method: verb) }.to raise_error(ActionController::RoutingError)
    end
  end

  it "uses POST /signup as the create path" do
    expect(Rails.application.routes.recognize_path("/signup", method: :post))
      .to include(controller: "users/registrations", action: "create")
  end

  it "rate limits the 6th sign up in 10 minutes" do
    5.times { post "/signup", params: { user: { email: "x" } } }
    post "/signup", params: valid_params

    expect(response).to redirect_to("/login")
    expect(flash[:alert]).to eq("Too many attempts. Please wait a few minutes and try again.")
  end

  it "redirects a logged-in user to /" do
    sign_in create(:user)
    get "/signup"

    expect(response).to redirect_to("/")
  end
end
