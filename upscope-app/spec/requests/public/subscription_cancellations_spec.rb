require "rails_helper"

RSpec.describe "Unsubscribe", type: :request do
  let(:page) { create(:status_page, name: "Acme") }
  let(:subscriber) { create(:status_page_subscriber, :confirmed, status_page: page, email: "reader@example.org") }

  it "shows a button on GET and changes nothing, because mail scanners follow links" do
    get "/subscriptions/#{subscriber.token}/unsubscribe"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Stop emails about Acme status to reader@example.org?")
    expect(response.headers["X-Robots-Tag"]).to eq("noindex, nofollow")
    expect(subscriber.reload).to be_confirmed
  end

  it "unsubscribes on POST from the button" do
    post "/subscriptions/#{subscriber.token}/unsubscribe"

    expect(response.body).to include("You are unsubscribed.")
    expect(subscriber.reload).to be_unsubscribed
  end

  it "takes the RFC 8058 one-click POST without a forgery token" do
    ActionController::Base.allow_forgery_protection = true
    post "/subscriptions/#{subscriber.token}/unsubscribe", params: "List-Unsubscribe=One-Click",
                                                           headers: { "CONTENT_TYPE" => "application/x-www-form-urlencoded" }

    expect(response).to have_http_status(:ok)
    expect(subscriber.reload).to be_unsubscribed
  ensure
    ActionController::Base.allow_forgery_protection = false
  end

  it "returns 404 for an unknown token" do
    post "/subscriptions/nope/unsubscribe"

    expect(response).to have_http_status(:not_found)
  end
end
