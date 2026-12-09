require "rails_helper"

RSpec.describe Ui::ModalComponent, type: :component do
  it "renders a labelled native dialog with body and footer" do
    render_inline(described_class.new(id: "confirm", title: "Delete monitor")) do |modal|
      modal.with_body { "Are you sure?" }
      modal.with_footer { "Footer buttons" }
    end

    dialog = page.find("dialog#confirm", visible: :all)
    expect(dialog[:"aria-labelledby"]).to eq("confirm-title")
    expect(dialog[:"data-action"]).to eq("click->ui--modal#backdrop")
    expect(page).to have_css("h2#confirm-title", text: "Delete monitor", visible: :all)
    expect(page).to have_css("dialog", text: "Are you sure?", visible: :all)
    expect(page).to have_css("dialog footer", text: "Footer buttons", visible: :all)
    expect(page).to have_css("button[aria-label='Close'][data-action='ui--modal#close']", visible: :all)
  end

  it "renders no footer without the slot" do
    render_inline(described_class.new(id: "info", title: "Info")) { |modal| modal.with_body { "Body" } }

    expect(page).to have_no_css("footer", visible: :all)
  end
end
