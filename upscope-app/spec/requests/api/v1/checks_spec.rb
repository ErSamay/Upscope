require "rails_helper"

RSpec.describe "API v1: monitors", type: :request do
  let(:account) { create(:account) }
  let(:raw) { "ups_test_#{SecureRandom.base58(32)}" }
  let!(:api_key) { create(:api_key, account: account, raw_key: raw) }
  let(:headers) { api_headers(raw) }

  describe "authentication" do
    it "answers 401 without a valid key, also for a revoked key and the Basic scheme" do
      get "/api/v1/monitors"
      expect(response).to have_http_status(:unauthorized)
      expect(json.dig("error", "code")).to eq("unauthorized")

      get "/api/v1/monitors", headers: { "Authorization" => "Basic #{Base64.strict_encode64("x:#{raw}")}" }
      expect(response).to have_http_status(:unauthorized)

      api_key.update!(revoked_at: Time.current)
      get "/api/v1/monitors", headers: headers
      expect(response).to have_http_status(:unauthorized)
    end

    it "does not take a session cookie or a key in the query string" do
      sign_in create(:membership, account: account).user
      get "/api/v1/monitors"
      expect(response).to have_http_status(:unauthorized)
      get "/api/v1/monitors?api_key=#{raw}"
      expect(response).to have_http_status(:unauthorized)
    end

    it "records last use" do
      get "/api/v1/monitors", headers: headers
      expect(api_key.reload.last_used_at).to be_present
    end
  end

  describe "GET /api/v1/monitors" do
    it "lists the workspace monitors with filters and pagination" do
      group = create(:check_group, account: account)
      web = create(:check, account: account, name: "Website", check_group: group, tag_names: "prod")
      create(:check, account: account, name: "Api", status: "down")
      create(:check, name: "Other workspace")

      get "/api/v1/monitors", headers: headers
      expect(json["data"].pluck("name")).to eq(%w[Api Website])
      expect(json["meta"]).to eq("page" => 1, "per_page" => 25, "total" => 2, "next_page" => nil)
      expect(json["data"].last).to include("id" => web.id, "kind" => "http", "group_id" => group.id, "tags" => [ "prod" ],
                                           "created_at" => web.created_at.utc.iso8601)

      get "/api/v1/monitors", params: { status: "down" }, headers: headers
      expect(json["data"].pluck("name")).to eq(%w[Api])
      get "/api/v1/monitors", params: { tag: "prod" }, headers: headers
      expect(json["data"].pluck("name")).to eq(%w[Website])
      get "/api/v1/monitors", params: { tag: "nope" }, headers: headers
      expect(json["data"]).to eq([])
      get "/api/v1/monitors", params: { group_id: group.id, q: "web" }, headers: headers
      expect(json["data"].pluck("name")).to eq(%w[Website])

      get "/api/v1/monitors", params: { per_page: 1 }, headers: headers
      expect(json["meta"]).to include("per_page" => 1, "next_page" => 2)
      get "/api/v1/monitors", params: { per_page: 1000 }, headers: headers
      expect(json["meta"]["per_page"]).to eq(100)
      get "/api/v1/monitors", params: { page: 9999 }, headers: headers
      expect(json["data"]).to eq([])
      expect(json["meta"]["next_page"]).to be_nil
    end
  end

  describe "GET /api/v1/monitors/:id" do
    it "shows one monitor with uptime, and filters secrets" do
      check = create(:check, account: account, created_at: 40.days.ago,
                             settings: { http_method: "POST" }, secret: { auth_username: "ops", auth_password: "hunter2" })

      get "/api/v1/monitors/#{check.id}", headers: headers

      data = json["data"]
      expect(data["settings"]).to include("http_method" => "POST", "auth_username" => "[FILTERED]", "auth_password" => "[FILTERED]")
      expect(response.body).not_to include("hunter2")
      expect(data["uptime"].keys).to eq(%w[24h 7d 30d])
    end

    it "is 404 for another workspace's monitor" do
      get "/api/v1/monitors/#{create(:check).id}", headers: headers

      expect(response).to have_http_status(:not_found)
      expect(json.dig("error", "code")).to eq("not_found")
    end
  end

  describe "writes" do
    let(:channel) { create(:alert_channel, :slack, account: account) }

    it "creates a monitor through the dashboard rules" do
      group = create(:check_group, account: account)
      body = { monitor: { name: "Website", kind: "http", target: "https://example.com", interval_seconds: 300, timeout_seconds: 30,
                          settings: { http_method: "HEAD" }, group_id: group.id, tags: %w[prod eu], alert_channel_ids: [ channel.id ] } }

      post "/api/v1/monitors", params: body.to_json, headers: headers

      expect(response).to have_http_status(:created)
      check = account.checks.sole
      expect(check).to have_attributes(name: "Website", check_group: group, alert_channel_ids: [ channel.id ])
      expect(check.next_check_at).to be_present
      expect(json["data"]).to include("tags" => %w[eu prod], "alert_channel_ids" => [ channel.id ])
    end

    it "answers 422 with details for invalid input and foreign ids" do
      post "/api/v1/monitors", params: { monitor: { name: "X", kind: "nope", target: "x" } }.to_json, headers: headers
      expect(response).to have_http_status(:unprocessable_content)
      expect(json.dig("error", "code")).to eq("validation_failed")
      expect(json.dig("error", "details", "kind")).to be_present

      post "/api/v1/monitors", params: { monitor: { name: "X", target: "https://example.com", group_id: create(:check_group).id,
                                                    alert_channel_ids: [ create(:alert_channel, :slack).id ] } }.to_json, headers: headers
      expect(response).to have_http_status(:unprocessable_content)
      expect(json.dig("error", "details").keys).to contain_exactly("group_id", "alert_channel_ids")
      expect(account.checks).to be_empty
    end

    it "answers 400 for a body that is not JSON or has no monitor key" do
      post "/api/v1/monitors", params: "{nope", headers: headers
      expect(response).to have_http_status(:bad_request)
      expect(json.dig("error", "code")).to eq("bad_request")

      post "/api/v1/monitors", params: { name: "x" }.to_json, headers: headers
      expect(response).to have_http_status(:bad_request)
    end

    it "updates without changing the kind and reschedules a new interval" do
      check = create(:check, account: account, interval_seconds: 300, next_check_at: 1.hour.from_now)

      patch "/api/v1/monitors/#{check.id}", params: { monitor: { name: "Renamed", kind: "tcp", interval_seconds: 60 } }.to_json, headers: headers

      expect(response).to have_http_status(:ok)
      expect(check.reload).to have_attributes(name: "Renamed", kind: "http", interval_seconds: 60)
      expect(check.next_check_at).to be <= 61.seconds.from_now
    end

    it "deletes with 204" do
      check = create(:check, account: account)

      delete "/api/v1/monitors/#{check.id}", headers: headers

      expect(response).to have_http_status(:no_content)
      expect(Check.exists?(check.id)).to be(false)
    end

    it "refuses writes with a read key" do
      check = create(:check, account: account)
      read_raw = "ups_test_#{SecureRandom.base58(32)}"
      create(:api_key, :read, account: account, raw_key: read_raw)

      delete "/api/v1/monitors/#{check.id}", headers: api_headers(read_raw)

      expect(response).to have_http_status(:forbidden)
      expect(json.dig("error", "code")).to eq("forbidden")
      expect(Check.exists?(check.id)).to be(true)
    end
  end

  describe "plan limits (spec 031)" do
    it "answers 403 plan_limit over the monitor limit, and 422 for a short interval" do
      account.update!(plan_key: "free")
      Check.insert_all(Array.new(50) { |n| { account_id: account.id, name: "m#{n}", kind: "http", target: "https://m#{n}.example.com",
                                             interval_seconds: 300, timeout_seconds: 30 } })

      post "/api/v1/monitors", params: { monitor: { name: "X", target: "https://example.com", interval_seconds: 300 } }.to_json, headers: headers

      expect(response).to have_http_status(:forbidden)
      expect(json["error"]).to eq("code" => "plan_limit", "message" => "Your plan allows 50 monitors.")

      check = Check.where(account: account).first
      patch "/api/v1/monitors/#{check.id}", params: { monitor: { interval_seconds: 60 } }.to_json, headers: headers
      expect(response).to have_http_status(:unprocessable_content)
    end

    it "answers 403 plan_limit when resuming over the limit" do
      account.update!(plan_key: "free")
      Check.insert_all(Array.new(50) { |n| { account_id: account.id, name: "m#{n}", kind: "http", target: "https://m#{n}.example.com",
                                             interval_seconds: 300, timeout_seconds: 30 } })
      paused = Check.where(account: account).first
      Check.insert_all([ { account_id: account.id, name: "extra", kind: "http", target: "https://x.example.com", interval_seconds: 300, timeout_seconds: 30 } ])
      Monitoring::PauseCheck.new(paused).call

      delete "/api/v1/monitors/#{paused.id}/pause", headers: headers

      expect(response).to have_http_status(:forbidden)
      expect(json.dig("error", "code")).to eq("plan_limit")
    end
  end
end
