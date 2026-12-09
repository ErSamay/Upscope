require "rails_helper"

RSpec.describe Ui::EmptyStateComponent, type: :component do
  it "renders title, body, icon and actions in a card" do
    render_inline(described_class.new(title: "No monitors yet", body: "Create one.", icon: "plus")) do |empty|
      empty.with_actions { "New monitor" }
    end

    expect(page).to have_css("section h3", text: "No monitors yet")
    expect(page).to have_css("p", text: "Create one.")
    expect(page).to have_css("svg", visible: :all)
    expect(page).to have_text("New monitor")
  end

  it "renders only the title" do
    render_inline(described_class.new(title: "Nothing here"))

    expect(page).to have_css("h3", text: "Nothing here")
    expect(page).to have_no_css("p")
    expect(page).to have_no_css("svg", visible: :all)
  end
end
