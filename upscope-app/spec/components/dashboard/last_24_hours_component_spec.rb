require "rails_helper"

RSpec.describe Dashboard::Last24HoursComponent, type: :component do
  def rows
    page.all("dl > div").to_h { |row| [ row.find("dt").text, row.find("dd").text ] }
  end

  it "shows the values" do
    stats = Dashboard::Overview::Last24Hours.new(uptime: 99.9821, incidents_count: 2, affected_count: 1, downtime_seconds: 840)

    render_inline(described_class.new(stats: stats))

    expect(rows).to eq("Overall uptime" => "99.982%", "Incidents" => "2", "Monitors affected" => "1", "Total downtime" => "14m")
    expect(page).to have_css("dd.text-up", text: "99.982%")
  end

  it "shows None and No data" do
    stats = Dashboard::Overview::Last24Hours.new(uptime: nil, incidents_count: 0, affected_count: 0, downtime_seconds: 0)

    render_inline(described_class.new(stats: stats))

    expect(rows).to include("Overall uptime" => "No data", "Total downtime" => "None")
  end
end
