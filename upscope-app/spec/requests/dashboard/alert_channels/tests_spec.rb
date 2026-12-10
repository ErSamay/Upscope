require "rails_helper"

RSpec.describe "Channel tests", type: :request do
  let(:user) { create(:user, :with_account) }
  let(:channel) { create(:alert_channel, :slack, account: user.accounts.sole) }

  before { sign_in user }

  it "enqueues a test, also for members" do
    user.memberships.sole.update_column(:role, "member") # skips the last owner rule (spec 026)

    expect { post "/integrations/#{channel.id}/test" }.to have_enqueued_job(Alerting::SendTestJob).with(channel.id, user.id)
    expect(flash[:notice]).to eq("Sending a test message...")
  end

  it "returns 404 for another account's channel" do
    post "/integrations/#{create(:alert_channel, :slack).id}/test"

    expect(response).to have_http_status(:not_found)
  end
end
