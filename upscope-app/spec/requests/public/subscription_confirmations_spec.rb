require "rails_helper"

RSpec.describe "Subscription confirmation", type: :request do
  let(:page) { create(:status_page, slug: "acme") }

  it "confirms and goes to the page with a notice" do
    subscriber = create(:status_page_subscriber, status_page: page, confirmation_sent_at: 47.hours.ago)

    get "/subscriptions/#{subscriber.token}/confirmation"

    expect(response).to redirect_to("/status/acme?notice=subscribed")
    expect(subscriber.reload).to be_confirmed
    expect(response.headers["Cache-Control"]).to include("no-store")
  end

  it "sends a page on a verified custom domain there" do
    page.update!(custom_domain: "status.acme.com")
    page.update_columns(domain_status: "verified")
    subscriber = create(:status_page_subscriber, status_page: page)

    get "/subscriptions/#{subscriber.token}/confirmation"

    expect(response).to redirect_to("https://status.acme.com/?notice=subscribed")
  end

  it "refuses a link older than 48 hours" do
    subscriber = create(:status_page_subscriber, status_page: page, confirmation_sent_at: 49.hours.ago)

    get "/subscriptions/#{subscriber.token}/confirmation"

    expect(response).to have_http_status(:gone)
    expect(response.body).to include("This link expired. Subscribe again.")
    expect(subscriber.reload).not_to be_confirmed
  end

  it "does not bring back someone who unsubscribed" do
    subscriber = create(:status_page_subscriber, :unsubscribed, status_page: page, confirmation_sent_at: 1.hour.ago)

    get "/subscriptions/#{subscriber.token}/confirmation"

    expect(response).to have_http_status(:gone)
    expect(subscriber.reload).to be_unsubscribed
  end

  it "returns 404 for an unknown token" do
    get "/subscriptions/nope/confirmation"

    expect(response).to have_http_status(:not_found)
  end
end
