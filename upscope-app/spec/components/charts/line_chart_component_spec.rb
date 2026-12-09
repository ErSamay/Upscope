require "rails_helper"

RSpec.describe Charts::LineChartComponent, type: :component do
  let(:start) { Time.utc(2026, 12, 9) }
  let(:range) { start...(start + 4.hours) }

  def points(*values)
    values.each_with_index.map { |value, index| [ start + index.hours, value ] }
  end

  it "draws one line with an area and an aria-label" do
    render_inline(described_class.new(points: points(100, 200, 300), range: range))

    expect(page).to have_css("svg[role='img'][aria-label='Response time, average 200 ms'][preserveaspectratio='none']")
    expect(page).to have_css("polyline", count: 1)
    expect(page).to have_css("polygon", count: 1)
    # 300 is the largest value, so the axis runs to 500: 100 ms sits at y 160 of 200
    expect(page.find("polyline")["points"]).to eq("0.0,160.0 200.0,120.0 400.0,80.0")
  end

  it "splits the line on nil and draws a lone point as a circle" do
    render_inline(described_class.new(points: points(100, 120, nil, 90, nil, 110, 130), range: start...(start + 7.hours)))

    expect(page).to have_css("polyline", count: 2)
    expect(page).to have_css("circle", count: 1)
  end

  it "labels both axes" do
    Time.use_zone("Asia/Kolkata") do
      render_inline(described_class.new(points: points(182), range: range))
    end

    expect(page).to have_text("200 ms")
    expect(page).to have_text("50 ms")
    expect(page).to have_text("05:30")
    expect(page).to have_text("09:30")
  end

  it "uses dates for long ranges" do
    render_inline(described_class.new(points: points(100), range: start...(start + 7.days)))

    expect(page).to have_text("Dec 9")
    expect(page).to have_text("Dec 16")
  end

  it "renders nothing without values" do
    render_inline(described_class.new(points: points(nil, nil), range: range))

    expect(page).to have_no_css("svg")
  end
end
