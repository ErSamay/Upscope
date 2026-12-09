require "rails_helper"

RSpec.describe Ui::StatusDotComponent, type: :component do
  {
    pending: [ "bg-idle", "Not checked yet" ],
    up: [ "bg-up", "Up" ],
    verifying: [ "bg-warn", "Verifying" ],
    down: [ "bg-down", "Down" ],
    paused: [ "bg-idle", "Paused" ],
    maintenance: [ "bg-info", "Maintenance" ]
  }.each do |status, (color, label)|
    it "renders #{status} with its color and a screen reader label" do
      render_inline(described_class.new(status: status))

      expect(page).to have_css("span.rounded-full.#{color}")
      expect(page).to have_css("span.sr-only", text: label)
      expect(page).to have_no_css(".animate-ping")
    end
  end

  it "adds a pulse ring" do
    render_inline(described_class.new(status: "down", pulse: true))

    expect(page).to have_css("span.animate-ping.bg-down")
  end

  it "raises for an unknown status" do
    expect { described_class.new(status: :broken) }.to raise_error(ArgumentError, /broken/)
  end
end
