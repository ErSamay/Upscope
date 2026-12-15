require "rails_helper"

RSpec.describe Plans::Usage do
  let(:account) { create(:account) }

  it "counts monitors, status pages and seats, with open invitations taking seats" do
    create_list(:check, 2, account: account)
    create(:status_page, account: account)
    create(:membership, account: account, role: "owner")
    create(:membership, account: account, role: "notify_only")
    create(:invitation, account: account, role: "admin")
    create(:invitation, account: account, role: "notify_only")
    create(:invitation, account: account, role: "member", revoked_at: Time.current)
    create(:invitation, account: account, role: "member", accepted_at: Time.current)

    usage = described_class.new(account)

    expect(usage).to have_attributes(monitors: 2, status_pages: 1, login_seats: 2, notify_seats: 2)
    expect(usage.for(:login_seats)).to eq(2)
  end

  it "uses 4 queries" do
    usage = described_class.new(account)
    expect(count_queries { usage.monitors; usage.status_pages; usage.login_seats; usage.notify_seats }).to eq(4)
  end
end
