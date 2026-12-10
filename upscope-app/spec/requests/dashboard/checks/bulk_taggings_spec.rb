require "rails_helper"

RSpec.describe "Add a tag to monitors", type: :request do
  let(:user) { create(:user, :with_account) }
  let(:account) { user.accounts.sole }
  let!(:checks) { create_list(:check, 2, account: account) }

  before { sign_in user }

  it "creates the tag and adds it to the selected monitors" do
    post "/monitors/bulk_tagging", params: { check_ids: checks.map(&:id), tag_name: " Critical ", return_to: "/monitors" }

    expect(response).to redirect_to("/monitors")
    expect(flash[:notice]).to eq("2 monitors got the tag critical.")
    expect(checks.map { it.tags.reload.map(&:name) }).to all(eq([ "critical" ]))
  end

  it "refuses an unsafe name and other accounts' monitors" do
    post "/monitors/bulk_tagging", params: { check_ids: checks.map(&:id), tag_name: "<b>" }
    expect(flash[:alert]).to start_with("Tag")
    expect(Tag.count).to eq(0)

    foreign = create(:check)
    post "/monitors/bulk_tagging", params: { check_ids: [ foreign.id ], tag_name: "eu" }
    expect(foreign.tags.reload).to be_empty
  end
end
