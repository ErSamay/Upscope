require "rails_helper"

RSpec.describe StatusPages::PublicView do
  let(:now) { Time.utc(2026, 12, 9, 12) }
  let(:account) { create(:account) }
  let(:page) { create(:status_page, account: account) }

  def row(name, display: nil, position: 0, **check_attrs)
    check = create(:check, account: account, name: name, created_at: now - 100.days, **check_attrs)
    create(:status_page_check, status_page: page, check: check, display_name: display, position: position)
  end

  it "lists services in order with public names, statuses and uptime" do
    travel_to(now) do
      api = row("api.internal", display: "API", position: 1, status: "down")
      row("web", position: 0, status: "up")
      create(:incident, check: api.check, started_at: now - 1.day)

      view = described_class.new(page.reload, now: now)

      expect(view.services.map(&:name)).to eq(%w[web API])
      expect(view.services.map(&:status)).to eq(%i[operational down])
      expect(view.services.first.days.size).to eq(90)
      # The window runs from the start of the 90th day ago until now: 89.5 days at noon.
      monitored = 89.5.days.to_f
      expect(view.services.last.uptime).to be_within(1e-9).of((monitored - 1.day) / monitored * 100)
      expect(view.overall).to eq(:partial)
    end
  end

  it "lists incidents of the last 14 days, newest first, at most 20" do
    travel_to(now) do
      check = row("web", display: "Website").check
      create(:incident, check: check, started_at: now - 20.days, resolved_at: now - 19.days, resolution: "recovered")
      21.times do |n|
        create(:incident, check: check, started_at: now - (n + 1).hours, resolved_at: now - (n + 1).hours + 10.minutes, resolution: "recovered")
      end

      incidents = described_class.new(page.reload, now: now).incidents

      expect(incidents.size).to eq(20)
      expect(incidents.first).to have_attributes(name: "Website", started_at: now - 1.hour, duration_seconds: 600)
      expect(incidents.map(&:started_at)).to eq(incidents.map(&:started_at).sort.reverse)
    end
  end

  it "uses a fixed number of queries however many monitors there are" do
    travel_to(now) do
      2.times { |n| row("m#{n}", position: n) }
      loaded = StatusPage.find(page.id)
      small = count_queries { described_class.new(loaded, now: now).then { [ it.services, it.overall, it.incidents ] } }
      5.times { |n| row("n#{n}", position: n + 2) }
      loaded = StatusPage.find(page.id)
      large = count_queries { described_class.new(loaded, now: now).then { [ it.services, it.overall, it.incidents ] } }

      expect(large).to eq(small)
      expect(large).to be <= 5
    end
  end

  it "lists maintenance in the next 7 days for windows that cover a monitor on the page (spec 024)" do
    travel_to(now) do
      api = row("api")
      other = create(:check, account: account)
      create(:maintenance_window, account: account, name: "Weekly", kind: "weekly", weekdays: [ 0 ], starts_on: Date.new(2026, 1, 1),
                                  applies_to_all: false, maintenance_window_checks_attributes: [ { check_id: api.check_id } ])
      create(:maintenance_window, account: account, name: "All", starts_on: Date.new(2026, 12, 10))
      create(:maintenance_window, account: account, name: "Other", starts_on: Date.new(2026, 12, 10),
                                  applies_to_all: false, maintenance_window_checks_attributes: [ { check_id: other.id } ])
      create(:maintenance_window, account: account, name: "Off", enabled: false, starts_on: Date.new(2026, 12, 10))
      create(:maintenance_window, account: account, name: "Late", starts_on: Date.new(2026, 12, 20))
      create(:maintenance_window, name: "Foreign", starts_on: Date.new(2026, 12, 10))

      view = described_class.new(page.reload, now: now)
      expect(view.upcoming_maintenance.map(&:name)).to eq(%w[All Weekly]) # Dec 10, then Sunday Dec 13
      expect(view.upcoming_maintenance.first).to have_attributes(starts_at: Time.utc(2026, 12, 10, 2), ends_at: Time.utc(2026, 12, 10, 4))
      fresh = StatusPage.find(page.id)
      expect(count_queries { described_class.new(fresh, now: now).upcoming_maintenance }).to eq(3) # rows, their checks, windows
    end
  end

  it "shows services in sections by group when the page shows groups (spec 025)" do
    travel_to(now) do
      web = create(:check_group, account: account, name: "Web", position: 1)
      api = create(:check_group, account: account, name: "API", position: 0)
      row("site", position: 0).check.update!(check_group: web)
      row("loose", position: 1)
      row("gateway", position: 2).check.update!(check_group: api)

      expect(described_class.new(page.reload, now: now).sections.map(&:name)).to eq([ nil ])

      page.update!(show_groups: true)
      sections = described_class.new(page.reload, now: now).sections
      expect(sections.map(&:name)).to eq([ "API", "Web", nil ])
      expect(sections.map { it.services.map(&:name) }).to eq([ [ "gateway" ], [ "site" ], [ "loose" ] ])
    end
  end
end
