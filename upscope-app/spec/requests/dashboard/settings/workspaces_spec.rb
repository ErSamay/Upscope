require "rails_helper"

RSpec.describe "Settings: workspace", type: :request do
  let(:owner) { create(:user, :with_account) }
  let(:account) { owner.accounts.sole }

  it "lets an admin edit the name and timezone but not delete" do
    admin = create(:membership, account: account, role: "admin")
    sign_in admin.user

    patch "/settings/workspace", params: { account: { name: "Acme", timezone: "Europe/Berlin" } }
    expect(account.reload).to have_attributes(name: "Acme", timezone: "Europe/Berlin")

    get "/settings/workspace"
    expect(response.body).not_to include("Delete workspace")
    delete "/settings/workspace", params: { password: "password123", confirm_name: "Acme" }
    expect(flash[:alert]).to eq("You do not have access to that.")
    expect(DeletionRequest.count).to eq(0)
  end

  it "asks the owner for the name and password, then emails a link" do
    sign_in owner

    delete "/settings/workspace", params: { password: "password123", confirm_name: "wrong" }
    expect(flash[:alert]).to eq("The workspace name does not match.")

    expect {
      delete "/settings/workspace", params: { password: "password123", confirm_name: account.name }
    }.to have_enqueued_mail(DeletionMailer, :confirm)
    expect(Account.exists?(account.id)).to be(true)
  end
end
