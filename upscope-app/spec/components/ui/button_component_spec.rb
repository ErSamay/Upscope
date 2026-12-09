require "rails_helper"

RSpec.describe Ui::ButtonComponent, type: :component do
  it "renders a primary medium button by default" do
    render_inline(described_class.new(label: "Save"))

    button = page.find("button", text: "Save")
    expect(button[:type]).to eq("button")
    expect(button[:class]).to include("bg-primary", "px-3.5")
  end

  {
    primary: "bg-primary",
    secondary: "bg-surface-raised",
    danger: "bg-down",
    ghost: "text-fg-muted"
  }.each do |variant, css_class|
    it "renders the #{variant} variant" do
      render_inline(described_class.new(label: "Go", variant: variant))

      expect(page.find("button")[:class]).to include(css_class)
    end
  end

  it "renders the small size" do
    render_inline(described_class.new(label: "Go", size: :sm))

    expect(page.find("button")[:class]).to include("px-2.5", "text-xs")
  end

  it "renders a link when href is given" do
    render_inline(described_class.new(label: "Docs", href: "/docs"))

    expect(page).to have_link("Docs", href: "/docs")
    expect(page).to have_no_css("button")
  end

  it "renders a disabled link without href" do
    render_inline(described_class.new(label: "Docs", href: "/docs", disabled: true))

    link = page.find("a", text: "Docs")
    expect(link[:href]).to be_nil
    expect(link[:"aria-disabled"]).to eq("true")
    expect(link[:class]).to include("opacity-50")
  end

  it "renders a disabled button" do
    render_inline(described_class.new(label: "Save", disabled: true))

    expect(page).to have_button("Save", disabled: true)
  end

  it "passes extra html options through and renders an icon" do
    render_inline(described_class.new(label: "Add", type: :submit, icon: "plus", data: { action: "x#y" }))

    button = page.find("button", text: "Add")
    expect(button[:type]).to eq("submit")
    expect(button[:"data-action"]).to eq("x#y")
    expect(button).to have_css("svg", visible: :all)
  end

  it "raises for an unknown variant" do
    expect { described_class.new(label: "x", variant: :pink) }.to raise_error(ArgumentError, /pink/)
  end
end
