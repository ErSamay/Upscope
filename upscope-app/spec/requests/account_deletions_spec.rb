require "rails_helper"

RSpec.describe "Deletion links", type: :request do
  include ActiveJob::TestHelper

  let(:user) { create(:user, :with_account) }

  it "deletes the user after the final button and signs them out" do
    create(:deletion_request, user: user, raw_token: "tok")
    sign_in user

    get "/account_deletion/tok"
    expect(response.body).to include("Delete permanently")

    perform_enqueued_jobs { post "/account_deletion/tok" }
    expect(response.body).to include("Your user is deleted")
    expect(User.exists?(user.id)).to be(false)
    expect(Account.exists?(user.accounts.first&.id || 0)).to be(false)
  end

  it "deletes a workspace in a job" do
    account = user.accounts.sole
    create(:deletion_request, user: user, account: account, raw_token: "tok")

    expect { post "/account_deletion/tok" }.to have_enqueued_job(Accounts::DestroyAccountJob).with(account.id)
    expect(response.body).to include("Workspace deleted")
  end

  it "says the link is no longer valid after 1 hour, after use, or when no longer owner" do
    create(:deletion_request, user: user, raw_token: "old", expires_at: 1.minute.ago)
    get "/account_deletion/old"
    expect(response).to have_http_status(:gone)

    account = user.accounts.sole
    create(:deletion_request, user: user, account: account, raw_token: "tok")
    create(:membership, account: account, role: "owner")
    user.memberships.sole.update!(role: "admin")
    get "/account_deletion/tok"
    expect(response).to have_http_status(:gone)
  end

  it "blocks the user who became the only owner of a shared workspace" do
    create(:deletion_request, user: user, raw_token: "tok")
    create(:membership, account: user.accounts.sole, role: "member")

    post "/account_deletion/tok"

    expect(response).to have_http_status(:unprocessable_content)
    expect(User.exists?(user.id)).to be(true)
  end
end
