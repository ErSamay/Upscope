require "rails_helper"

RSpec.describe "Status page subscribers", type: :request do
  let(:user) { create(:user, :with_account) }
  let(:account) { user.accounts.sole }
  let(:page) { create(:status_page, account: account, name: "Acme") }

  before { sign_in user }

  it "lists subscribers with their status, newest first, and searches by email" do
    create(:status_page_subscriber, :confirmed, status_page: page, email: "ann@example.org", created_at: 2.days.ago)
    create(:status_page_subscriber, status_page: page, email: "bob@example.org", created_at: 1.day.ago)
    create(:status_page_subscriber, :unsubscribed, status_page: page, email: "cy@example.org")
    create(:status_page_subscriber, email: "other@example.org")

    get "/status_pages/#{page.id}/subscribers"
    expect(response.body.scan(/[a-z]+@example\.org/).uniq).to eq(%w[cy@example.org bob@example.org ann@example.org])
    expect(response.body).to include("Confirmed").and include("Pending").and include("Unsubscribed").and include("1 confirmed subscriber")

    get "/status_pages/#{page.id}/subscribers", params: { q: "BOB" }
    expect(response.body).to include("bob@example.org").and not_include("ann@example.org")
  end

  it "shows 50 per page" do
    create_list(:status_page_subscriber, 51, status_page: page)

    get "/status_pages/#{page.id}/subscribers"
    expect(response.body.scan("data-testid=\"subscriber-email\"").size).to eq(50)
  end

  it "removes a subscriber by marking them unsubscribed" do
    subscriber = create(:status_page_subscriber, :confirmed, status_page: page)

    delete "/status_pages/#{page.id}/subscribers/#{subscriber.id}"

    expect(response).to redirect_to("/status_pages/#{page.id}/subscribers")
    expect(subscriber.reload).to be_unsubscribed
  end

  it "is for owners and admins only" do
    account.memberships.sole.update_column(:role, "member") # skips the last owner rule (spec 026)

    get "/status_pages/#{page.id}/subscribers"
    expect(response).to have_http_status(:see_other)
    expect(flash[:alert]).to be_present

    get "/status_pages/#{page.id}/edit", params: { tab: "settings" }
    expect(response.body).not_to include("View subscribers")
  end

  it "returns 404 for another account's page" do
    get "/status_pages/#{create(:status_page).id}/subscribers"
    expect(response).to have_http_status(:not_found)
  end

  it "returns 404 for another page's subscriber" do
    delete "/status_pages/#{page.id}/subscribers/#{create(:status_page_subscriber).id}"
    expect(response).to have_http_status(:not_found)
  end

  it "saves the subscriber settings and shows the count" do
    create(:status_page_subscriber, :confirmed, status_page: page)

    patch "/status_pages/#{page.id}", params: { tab: "settings", status_page: { subscriptions_enabled: "0", subscriber_delay_minutes: "15" } }
    expect(page.reload).to have_attributes(subscriptions_enabled: false, subscriber_delay_minutes: 15)

    get "/status_pages/#{page.id}/edit", params: { tab: "settings" }
    expect(response.body).to include("1 confirmed subscriber").and include("View subscribers")
  end
end
