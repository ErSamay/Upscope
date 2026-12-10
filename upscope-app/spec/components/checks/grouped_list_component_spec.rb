require "rails_helper"

RSpec.describe Checks::GroupedListComponent, type: :component do
  let(:account) { create(:account) }

  it "renders sections in group order with counts and a status summary, ungrouped last, empty groups left out" do
    api = create(:check_group, account: account, name: "API", position: 1)
    web = create(:check_group, account: account, name: "Web", position: 0)
    create(:check_group, account: account, name: "Empty", position: 2)
    ids = [ create(:check, account: account, check_group: api, status: "down"),
            create(:check, account: account, check_group: api, status: "up"),
            create(:check, account: account, check_group: api, status: "up"),
            create(:check, account: account, check_group: web, status: "up"),
            create(:check, account: account, status: "paused") ].map(&:id)
    checks = Check.where(id: ids).includes(:check_group, :tags).order(:id).to_a

    render_inline(described_class.new(checks: checks, groups: account.check_groups.ordered.to_a, uptimes: {},
                                      return_to: "/monitors", columns: 9))

    headers = page.all("[data-testid='group-header']").map { it.text.squish }
    expect(headers.size).to eq(3)
    expect(headers[0]).to start_with("Web 1")
    expect(headers[1]).to include("API 3").and include("1 down, 2 up")
    expect(headers[2]).to include("No group 1").and include("1 paused")
    expect(page).to have_css("tr[id^='check_']", count: 5)
  end
end
