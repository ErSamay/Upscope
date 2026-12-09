require "rails_helper"

RSpec.describe Ui::IconComponent, type: :component do
  it "inlines the SVG with size, class and aria-hidden" do
    render_inline(described_class.new(name: "plus", size: 16, class_name: "text-up"))

    svg = page.find("svg", visible: :all)
    expect(svg[:width]).to eq("16")
    expect(svg[:height]).to eq("16")
    expect(svg[:class]).to eq("text-up")
    expect(svg[:"aria-hidden"]).to eq("true")
    expect(svg[:stroke]).to eq("currentColor")
    expect(page.native.to_html.scan("aria-hidden").size).to eq(1)
  end

  it "raises for an unknown name" do
    expect { described_class.new(name: "not-an-icon") }.to raise_error(ArgumentError, /not-an-icon/)
  end

  it "rejects names that try to leave the icon folder" do
    expect { described_class.new(name: "../icons/plus") }.to raise_error(ArgumentError)
  end
end
