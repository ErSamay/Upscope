require "rails_helper"

RSpec.describe Dashboard::AccountMenuComponent, type: :component do
  let(:user) { build(:user, name: "Samay Jain", email: "samay@example.com") }

  before { render_inline(described_class.new(user: user)) }

  it "shows initials and the name" do
    expect(page).to have_css("span.rounded-full", text: "SJ")
    expect(page).to have_css("span.truncate[title='Samay Jain']", text: "Samay Jain")
  end

  it "shows the email as muted text, not a link" do
    expect(page).to have_css("[role='menu'] div.text-fg-muted", text: "samay@example.com", visible: :all)
    expect(page).to have_no_link("samay@example.com", visible: :all)
  end

  it "has a log out button that sends DELETE" do
    expect(page).to have_css("form[action='/logout'] input[name='_method'][value='delete']", visible: :all)
    expect(page).to have_css("form button.text-down[role='menuitem']", text: "Log out", visible: :all)
  end

  it "has an accessible trigger" do
    expect(page).to have_button("Open account menu")
  end
end
