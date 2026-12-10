require "rails_helper"

RSpec.describe "Status page monitor search", type: :request do
  let(:user) { create(:user, :with_account) }
  let(:account) { user.accounts.sole }

  before { sign_in user }

  it "finds the account's monitors and leaves out added ones" do
    shop = create(:check, account: account, name: "Shop")
    create(:check, account: account, name: "Shop API")
    create(:check, account: account, name: "Blog")
    create(:check, name: "Shop of another account")

    get "/status_pages/monitor_search", params: { q: "shop", exclude: "#{shop.id},abc" }

    expect(response).to have_http_status(:ok)
    page = Capybara.string(response.body)
    expect(page).to have_css("turbo-frame#monitor-search-results")
    expect(page.all("[data-check-name]").map { it["data-check-name"] }).to eq([ "Shop API" ])
  end
end
