require "rails_helper"

RSpec.describe "API v1: incidents", type: :request do
  let(:raw) { "ups_test_#{SecureRandom.base58(32)}" }
  let(:api_key) { create(:api_key, :read, raw_key: raw) }
  let(:check) { create(:check, account: api_key.account) }

  it "lists, filters and shows incidents of the workspace" do
    open_one = create(:incident, check: check, started_at: 1.hour.ago)
    old = create(:incident, :resolved, check: check, started_at: 3.days.ago, resolved_at: 2.days.ago)
    create(:incident_event, incident: open_one, occurred_at: 1.hour.ago)
    create(:incident)

    get "/api/v1/incidents", headers: api_headers(raw)
    expect(json["data"].pluck("id")).to eq([ open_one.id, old.id ])
    expect(json["data"].first).to include("state" => "open", "monitor_id" => check.id, "resolved_at" => nil)

    get "/api/v1/incidents", params: { state: "resolved" }, headers: api_headers(raw)
    expect(json["data"].pluck("id")).to eq([ old.id ])
    get "/api/v1/incidents", params: { since: 1.day.ago.utc.iso8601 }, headers: api_headers(raw)
    expect(json["data"].pluck("id")).to eq([ open_one.id ])
    get "/api/v1/incidents", params: { since: "yesterday" }, headers: api_headers(raw)
    expect(response).to have_http_status(:bad_request)

    get "/api/v1/incidents/#{open_one.id}", headers: api_headers(raw)
    expect(json.dig("data", "events")).to eq([ { "kind" => "opened", "occurred_at" => open_one.events.sole.occurred_at.utc.iso8601 } ])
    get "/api/v1/monitors/#{check.id}/incidents", headers: api_headers(raw)
    expect(json["data"].size).to eq(2)
    get "/api/v1/incidents/#{create(:incident).id}", headers: api_headers(raw)
    expect(response).to have_http_status(:not_found)
  end
end
