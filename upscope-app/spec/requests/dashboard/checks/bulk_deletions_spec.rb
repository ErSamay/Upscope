require "rails_helper"

RSpec.describe "Bulk delete", type: :request do
  let(:user) { create(:user, :with_account) }
  let(:account) { user.accounts.sole }

  before { sign_in user }

  it "deletes many and ignores foreign ids" do
    mine = create_list(:check, 2, account: account)
    foreign = create(:check)

    expect { post "/monitors/bulk_deletion", params: { check_ids: mine.map(&:id) + [ foreign.id ] } }
      .to change(Check, :count).by(-2)
    expect(flash[:notice]).to eq("2 monitors deleted.")
    expect(foreign.reload).to be_present
  end

  it "refuses more than 100 ids" do
    check = create(:check, account: account)

    expect { post "/monitors/bulk_deletion", params: { check_ids: [ check.id ] + (1..100).to_a } }.not_to change(Check, :count)
    expect(flash[:alert]).to eq("Too many monitors selected. The limit is 100.")
  end
end
