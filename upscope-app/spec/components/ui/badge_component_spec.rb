require "rails_helper"

RSpec.describe Ui::BadgeComponent, type: :component do
  it "renders the label with the neutral tone by default" do
    render_inline(described_class.new(label: "Free"))

    expect(page).to have_css("span.bg-surface-raised.text-fg-muted", text: "Free")
  end

  {
    up: "text-up",
    down: "text-down",
    warn: "text-warn",
    info: "text-info",
    primary: "bg-primary/15"
  }.each do |tone, css_class|
    it "renders the #{tone} tone" do
      render_inline(described_class.new(label: "Label", tone: tone))

      expect(page.find("span")[:class]).to include(css_class)
    end
  end

  it "raises for an unknown tone" do
    expect { described_class.new(label: "x", tone: :neon) }.to raise_error(ArgumentError, /neon/)
  end
end
