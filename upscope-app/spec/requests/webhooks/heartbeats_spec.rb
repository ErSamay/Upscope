require "rails_helper"

RSpec.describe "Heartbeat pings", type: :request do
  let(:check) { create(:check, :heartbeat) }

  %i[get post head].each do |verb|
    it "accepts #{verb.upcase} and records the ping" do
      send(verb, "/hb/#{check.heartbeat_token}")

      expect(response).to have_http_status(:ok)
      expect(response.body).to eq(verb == :head ? "" : "OK")
      expect(check.reload).to be_up
      expect(response.headers["Set-Cookie"]).to be_nil
    end
  end

  it "answers 404 for an unknown token and writes nothing" do
    get "/hb/#{'x' * 32}"

    expect(response).to have_http_status(:not_found)
    expect(CheckResult.count).to eq(0)
  end

  it "does not route a token of the wrong shape" do
    get "/hb/short"

    expect(response).to have_http_status(:not_found)
  end

  it "answers OK for a paused check without recording" do
    check.update_columns(status: "paused")

    post "/hb/#{check.heartbeat_token}"

    expect(response.body).to eq("OK")
    expect(CheckResult.count).to eq(0)
  end

  it "rate limits a token after 30 pings a minute" do
    30.times { get "/hb/#{check.heartbeat_token}" }
    expect(response).to have_http_status(:ok)

    get "/hb/#{check.heartbeat_token}"

    expect(response).to have_http_status(:too_many_requests)
  end

  it "answers 404 once the monitor is deleted" do
    token = check.heartbeat_token
    Monitoring::DestroyCheck.new(check).call

    get "/hb/#{token}"

    expect(response).to have_http_status(:not_found)
  end
end
