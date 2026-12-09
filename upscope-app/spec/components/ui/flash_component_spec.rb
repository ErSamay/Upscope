require "rails_helper"

RSpec.describe Ui::FlashComponent, type: :component do
  it "renders a notice as success" do
    render_inline(described_class.new(flash: { notice: "Saved" }))

    expect(page).to have_css("[role='status'][data-flash-kind='notice']", text: "Saved")
    expect(page).to have_button("Close")
    expect(page).to have_css("[data-controller='ui--dismiss'] [data-action='ui--dismiss#remove']")
  end

  it "renders an alert as error" do
    render_inline(described_class.new(flash: { alert: "Failed" }))

    expect(page).to have_css("[role='alert'][data-flash-kind='alert']", text: "Failed")
  end

  it "renders nothing when empty" do
    render_inline(described_class.new(flash: {}))

    expect(page).to have_no_css("#flash")
  end

  it "ignores other flash keys" do
    render_inline(described_class.new(flash: { other: "Hidden" }))

    expect(page).to have_no_css("#flash")
  end

  it "escapes HTML in the message" do
    render_inline(described_class.new(flash: { notice: "<script>alert(1)</script>" }))

    expect(page).to have_no_css("script")
    expect(page).to have_text("<script>alert(1)</script>")
  end
end
