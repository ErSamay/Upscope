require "rails_helper"

RSpec.describe "Status page subscribe form", type: :request do
  let!(:page) { create(:status_page, slug: "acme") }

  it "shows the form, takes an email and sends a confirmation, with the same answer for known emails" do
    get "/status/acme"
    expect(response.body).to include("Subscribe to updates").and include('action="/status/acme/subscriptions"')

    expect { post "/status/acme/subscriptions", params: { email: "reader@example.org" } }
      .to have_enqueued_mail(SubscriberMailer, :confirmation)
    expect(response).to redirect_to("/status/acme?notice=check_inbox")

    create(:status_page_subscriber, :confirmed, status_page: page, email: "known@example.org")
    expect { post "/status/acme/subscriptions", params: { email: "known@example.org" } }.not_to have_enqueued_mail
    expect(response).to redirect_to("/status/acme?notice=check_inbox")

    get "/status/acme?notice=check_inbox"
    expect(response.body).to include("Check your inbox to confirm.")
  end

  it "says so for a bad email" do
    post "/status/acme/subscriptions", params: { email: "nope" }

    expect(response).to redirect_to("/status/acme?notice=invalid_email")
  end

  it "allows 5 per hour per IP" do
    5.times { |i| post "/status/acme/subscriptions", params: { email: "r#{i}@example.org" } }
    expect { post "/status/acme/subscriptions", params: { email: "r9@example.org" } }.not_to have_enqueued_mail
    expect(response).to redirect_to("/status/acme?notice=too_many")
  end

  it "allows 20 per hour per page, from any IP" do
    20.times { |i| post "/status/acme/subscriptions", params: { email: "r#{i}@example.org" }, env: { "REMOTE_ADDR" => "203.0.113.#{i}" } }
    post "/status/acme/subscriptions", params: { email: "late@example.org" }, env: { "REMOTE_ADDR" => "198.51.100.1" }

    expect(response).to redirect_to("/status/acme?notice=too_many")
    expect(page.subscribers.count).to eq(20)
  end

  it "has no form and returns 404 when subscriptions are off" do
    page.update!(subscriptions_enabled: false)

    get "/status/acme"
    expect(response.body).not_to include("Subscribe to updates")
    post "/status/acme/subscriptions", params: { email: "reader@example.org" }
    expect(response).to have_http_status(:not_found)
  end

  it "returns 404 on a protected page the visitor has not unlocked" do
    page.update!(password_enabled: true, password: "correct horse")

    post "/status/acme/subscriptions", params: { email: "reader@example.org" }
    expect(response).to have_http_status(:not_found)
  end

  it "works on a verified custom domain" do
    page.update!(custom_domain: "status.acme.com")
    page.update_columns(domain_status: "verified")
    host! "status.acme.com"

    get "/"
    expect(response.body).to include('action="/subscriptions"')
    post "/subscriptions", params: { email: "reader@example.org" }
    expect(response).to redirect_to("http://status.acme.com/?notice=check_inbox")
  end
end
