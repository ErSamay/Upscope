require "rails_helper"

RSpec.describe "Monitor tags", type: :request do
  let(:user) { create(:user, :with_account) }
  let(:account) { user.accounts.sole }
  let!(:tag) { create(:tag, account: account, name: "eu") }

  before { sign_in user }

  it "lists, renames, recolors and deletes tags" do
    get "/monitors/tags"
    expect(response.body).to include("eu")

    patch "/monitors/tags/#{tag.id}", params: { tag: { name: "Europe", color: "green" } }
    expect(tag.reload).to have_attributes(name: "europe", color: "green")

    delete "/monitors/tags/#{tag.id}"
    expect(Tag.exists?(tag.id)).to be(false)
  end

  it "refuses a name that already exists" do
    create(:tag, account: account, name: "critical")

    patch "/monitors/tags/#{tag.id}", params: { tag: { name: "Critical" } }

    expect(flash[:alert]).to eq("Name already exists")
    expect(tag.reload.name).to eq("eu")
  end

  it "returns 404 for another account's tag" do
    delete "/monitors/tags/#{create(:tag).id}"

    expect(response).to have_http_status(:not_found)
  end
end
