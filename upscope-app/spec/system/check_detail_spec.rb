require "rails_helper"

RSpec.describe "Monitor detail", type: :system do
  let(:user) { create(:user, :with_account) }
  let(:now) { Time.current.change(usec: 0) }
  let!(:check) do
    create(:check, account: user.accounts.sole, name: "Shop", status: "up", created_at: now - 40.days,
                   status_changed_at: now - 2.hours, last_checked_at: now - 30.seconds)
  end

  before do
    sign_in user
    CheckResult.insert!({ check_id: check.id, checked_at: now - 5.minutes, passed: true, response_time_ms: 120 })
    CheckStatHourly.create!(check: check, bucket_start: (now - 2.hours).utc.beginning_of_hour, checks_count: 2,
                            responses_count: 2, response_time_sum_ms: 600)
  end

  it "opens from the list and switches the chart range without a full reload" do
    visit "/monitors"
    click_link "Shop"

    expect(page).to have_css("h1", text: "Shop")
    expect(page).to have_text("24 hours")
    expect(page).to have_css("div[role='img'] span", count: 30)
    expect(page).to have_css("svg[aria-label='Response time, average 120 ms']")

    page.execute_script("window.notReloaded = true")
    within("turbo-frame#response_time") { click_link "7 days" }

    expect(page).to have_text("Grouped by hour (UTC)")
    expect(page).to have_css("svg[aria-label='Response time, average 300 ms']")
    expect(page).to have_current_path("/monitors/#{check.id}?range=7d")
    expect(page.evaluate_script("window.notReloaded")).to be(true)
  end

  it "refreshes itself while visible and keeps the scroll position" do
    visit "/monitors/#{check.id}"
    expect(page).to have_css("h1", text: "Shop")
    page.execute_script("window.notReloaded = true; window.scrollTo(0, 200)")
    scroll = page.evaluate_script("window.scrollY")

    check.update!(name: "Shop renamed")
    # 60 seconds in the app; 1 second here
    page.execute_script("document.querySelector('[data-controller=\"ui--auto-refresh\"]').setAttribute('data-ui--auto-refresh-interval-value', '1')")

    expect(page).to have_css("h1", text: "Shop renamed", wait: 5)
    expect(page.evaluate_script("window.notReloaded")).to be(true)
    expect(page.evaluate_script("window.scrollY")).to eq(scroll)
  end
end
