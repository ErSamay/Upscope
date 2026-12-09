require "rails_helper"

RSpec.describe Dashboard::DownNowComponent, type: :component do
  let(:now) { Time.utc(2026, 12, 9, 12) }

  it "shows each down monitor with its duration and cause, and the more link" do
    down = create(:check, name: "API", status: "down", status_changed_at: now - (3.days + 2.hours))
    create(:incident, check: down, cause_code: "timeout")
    verifying = create(:check, name: "Blog", status: "verifying", status_changed_at: now - 12.minutes)
    checks = Check.where(id: [ down.id, verifying.id ]).includes(:open_incident).order(:status_changed_at).to_a

    render_inline(described_class.new(checks: checks, more_count: 40, no_active_checks: false, now: now))

    expect(page).to have_css("li", count: 2)
    expect(page.all("li").first).to have_text("API")
    expect(page.all("li").first).to have_text("for 3d 2h")
    expect(page.all("li").first).to have_text("Timeout")
    expect(page.all("li").last).to have_text("Verifying")
    expect(page).to have_link("and 40 more", href: "/monitors?status=down")
  end

  it "says all monitors are up" do
    render_inline(described_class.new(checks: [], more_count: 0, no_active_checks: false, now: now))

    expect(page).to have_text("All monitors are up.")
    expect(page).to have_no_link("more")
  end

  it "says there are no active monitors" do
    render_inline(described_class.new(checks: [], more_count: 0, no_active_checks: true, now: now))

    expect(page).to have_text("No active monitors.")
  end
end
