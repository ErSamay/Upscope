require "rails_helper"

RSpec.describe "Bulk pause and resume", type: :request do
  let(:user) { create(:user, :with_account) }
  let(:account) { user.accounts.sole }
  let(:mine) { create_list(:check, 3, account: account, status: "up") }
  let(:foreign) { create(:check, status: "up") }

  before { sign_in user }

  it "pauses many, ignores foreign ids and counts real changes" do
    mine.first.update_columns(status: "paused")

    post "/monitors/bulk_pause", params: { check_ids: mine.map(&:id) + [ foreign.id ], return_to: "/monitors?sort=status" }

    expect(response).to redirect_to("/monitors?sort=status")
    expect(flash[:notice]).to eq("2 monitors paused.")
    expect(mine.map { |check| check.reload.status }).to all(eq("paused"))
    expect(foreign.reload.status).to eq("up")
  end

  it "resumes many" do
    mine.each { |check| Monitoring::PauseCheck.new(check).call }

    delete "/monitors/bulk_pause", params: { check_ids: mine.first(1).map(&:id) }

    expect(flash[:notice]).to eq("1 monitor resumed.")
    expect(mine.first.reload).to be_pending
  end

  it "refuses more than 100 ids" do
    post "/monitors/bulk_pause", params: { check_ids: (1..101).to_a.map(&:to_s).tap { |ids| ids[0] = mine.first.id.to_s } }

    expect(response).to redirect_to("/monitors")
    expect(flash[:alert]).to eq("Too many monitors selected. The limit is 100.")
    expect(mine.first.reload.status).to eq("up")
  end
end
