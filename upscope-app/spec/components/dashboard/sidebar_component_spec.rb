require "rails_helper"

RSpec.describe Dashboard::SidebarComponent, type: :component do
  let(:user) { build(:user, name: "Samay Jain", email: "samay@example.com") }

  it "renders the wordmark, items, the active item and the account block" do
    render_inline(described_class.new(items: Dashboard::Navigation::ITEMS, active_key: "dashboard", user: user))

    expect(page).to have_link("Upscope", href: "/")
    expect(page).to have_css("nav a[aria-current='page'].bg-surface-raised", text: "Dashboard")
    expect(page).to have_css("span[title='Samay Jain']", text: "Samay Jain")
    expect(page).to have_css("span.rounded-full", text: "SJ")
  end

  it "marks no item when another key is active" do
    render_inline(described_class.new(items: Dashboard::Navigation::ITEMS, active_key: :status_pages, user: user))

    expect(page).to have_css("nav a.text-fg-muted", text: "Dashboard")
    expect(page).to have_no_css("nav a[aria-current]")
  end
end
