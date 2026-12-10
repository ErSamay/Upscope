require "rails_helper"

RSpec.describe "Move monitors to a group", type: :request do
  let(:user) { create(:user, :with_account) }
  let(:account) { user.accounts.sole }
  let(:group) { create(:check_group, account: account, name: "Web") }
  let!(:checks) { create_list(:check, 2, account: account) }

  before { sign_in user }

  it "moves the selected monitors, and back to no group" do
    post "/monitors/bulk_grouping", params: { check_ids: checks.map(&:id), check_group_id: group.id, return_to: "/monitors" }
    expect(response).to redirect_to("/monitors")
    expect(flash[:notice]).to eq("2 monitors moved to Web.")
    expect(checks.map { it.reload.check_group_id }).to all(eq(group.id))

    post "/monitors/bulk_grouping", params: { check_ids: [ checks.first.id ], check_group_id: "" }
    expect(checks.first.reload.check_group_id).to be_nil
  end

  it "leaves other accounts' monitors alone and refuses their groups" do
    foreign = create(:check)
    post "/monitors/bulk_grouping", params: { check_ids: [ foreign.id ], check_group_id: group.id }
    expect(foreign.reload.check_group_id).to be_nil

    post "/monitors/bulk_grouping", params: { check_ids: checks.map(&:id), check_group_id: create(:check_group).id }
    expect(response).to have_http_status(:not_found)
  end
end
