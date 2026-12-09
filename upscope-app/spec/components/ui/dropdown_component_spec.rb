require "rails_helper"

RSpec.describe Ui::DropdownComponent, type: :component do
  it "renders the trigger and a hidden menu with items" do
    render_inline(described_class.new) do |dropdown|
      dropdown.with_trigger { "Actions" }
      dropdown.with_item(label: "Edit", href: "/edit")
      dropdown.with_item(label: "Pause")
    end

    expect(page).to have_css("[data-controller='ui--dropdown'] button[aria-expanded='false']", text: "Actions")
    expect(page).to have_css("[role='menu'][hidden].right-0", visible: :all)
    expect(page).to have_css("a[role='menuitem'][href='/edit']", text: "Edit", visible: :all)
    expect(page).to have_css("button[role='menuitem']", text: "Pause", visible: :all)
  end

  it "renders a danger item in red" do
    render_inline(described_class.new(align: :left)) do |dropdown|
      dropdown.with_trigger { "Actions" }
      dropdown.with_item(label: "Remove", tone: :danger)
    end

    expect(page).to have_css("[role='menu'].left-0", visible: :all)
    expect(page).to have_css("[role='menuitem'].text-down", text: "Remove", visible: :all)
  end

  it "renders a delete item as a form" do
    render_inline(described_class.new) do |dropdown|
      dropdown.with_trigger { "Actions" }
      dropdown.with_item(label: "Delete", href: "/checks/1", method: :delete, tone: :danger)
    end

    expect(page).to have_css("form[action='/checks/1'] input[name='_method'][value='delete']", visible: :all)
    expect(page).to have_css("form button[role='menuitem']", text: "Delete", visible: :all)
  end

  it "renders the trigger without a menu when there are no items" do
    render_inline(described_class.new) { |dropdown| dropdown.with_trigger { "Actions" } }

    expect(page).to have_button("Actions")
    expect(page).to have_no_css("[role='menu']", visible: :all)
  end
end
