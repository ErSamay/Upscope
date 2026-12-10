require "rails_helper"

RSpec.describe "Monitor groups", type: :request do
  let(:user) { create(:user, :with_account) }
  let(:account) { user.accounts.sole }

  before { sign_in user }

  it "lists, creates, renames, reorders and deletes groups" do
    post "/monitors/groups", params: { check_group: { name: "Production API" } }
    expect(response).to redirect_to("/monitors/groups")
    group = account.check_groups.sole

    get "/monitors/groups"
    expect(response.body).to include("Production API")

    patch "/monitors/groups/#{group.id}", params: { check_group: { name: "Prod", position: "5" } }
    expect(group.reload).to have_attributes(name: "Prod", position: 5)

    check = create(:check, account: account, check_group: group)
    delete "/monitors/groups/#{group.id}"
    expect(check.reload.check_group_id).to be_nil
  end

  it "answers the form modal with a Turbo Stream that selects the new group, and shows errors" do
    post "/monitors/groups", params: { check_group: { name: "Web" } }, as: :turbo_stream
    expect(response.media_type).to eq("text/vnd.turbo-stream.html")
    expect(response.body).to include("check-group-field").and include(%(<option value="#{account.check_groups.sole.id}" selected>Web</option>))

    post "/monitors/groups", params: { check_group: { name: "web" } }, as: :turbo_stream
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("already exists")
  end

  it "returns 404 for another account's group" do
    patch "/monitors/groups/#{create(:check_group).id}", params: { check_group: { name: "x" } }

    expect(response).to have_http_status(:not_found)
  end
end
