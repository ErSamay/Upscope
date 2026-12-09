require "rails_helper"

RSpec.describe Checks::UptimeBarComponent, type: :component do
  let(:days) do
    (Date.new(2026, 11, 10)..Date.new(2026, 12, 9)).map { |date| { date: date, uptime: 100.0, downtime_seconds: 0 } }.tap do |list|
      list[0] = { date: list[0][:date], uptime: nil, downtime_seconds: 0 }
      list[1] = { date: list[1][:date], uptime: 99.931, downtime_seconds: 60 }
      list[2] = { date: list[2][:date], uptime: 50.0, downtime_seconds: 43_200 }
    end
  end

  it "draws 30 bars with titles and colors" do
    render_inline(described_class.new(days: days))

    expect(page).to have_css("div[role='img'] span", count: 30)
    expect(page).to have_css("span.bg-idle\\/40[title='Nov 10: No data']")
    expect(page).to have_css("span.bg-up[title='Nov 11: 99.931%, down 1m']")
    expect(page).to have_css("span.bg-down[title='Nov 12: 50.000%, down 12h']")
    expect(page).to have_css("span.bg-up[title='Dec 9: 100%']")
  end
end
