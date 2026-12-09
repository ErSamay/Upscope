require "rails_helper"

RSpec.describe "Incidents", type: :request do
  let(:user) { create(:user, :with_account) }
  let(:account) { user.accounts.sole }
  let(:check) { create(:check, account: account, name: "Shop") }

  context "when logged out" do
    it "redirects to /login" do
      incident = create(:incident)

      [ "/incidents", "/incidents/#{incident.id}" ].each do |path|
        get path
        expect(response).to redirect_to("/login")
      end
    end
  end

  context "when logged in" do
    before { sign_in user }

    describe "GET /incidents" do
      let!(:ongoing) { create(:incident, check: check, started_at: 5.minutes.ago, cause_code: "unexpected_status", status_code: 503) }
      let!(:resolved) { create(:incident, :resolved, check: check, started_at: 2.hours.ago, resolved_at: 1.hour.ago) }

      before { create(:incident, check: create(:check, name: "Other account site")) }

      it "lists this account's incidents, newest first" do
        get "/incidents"

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Ongoing for 5m", "HTTP 503", "1h")
        expect(response.body).not_to include("Other account site")
        expect(response.body.index("/incidents/#{ongoing.id}")).to be < response.body.index("/incidents/#{resolved.id}")
        expect(response.body).to include('aria-current="page" href="/incidents"')
        expect(response.body).to include("turbo-cable-stream-source", 'name="turbo-refresh-method" content="morph"')
      end

      it "filters ongoing" do
        get "/incidents", params: { status: "ongoing" }

        expect(response.body).to include("/incidents/#{ongoing.id}")
        expect(response.body).not_to include("/incidents/#{resolved.id}")
      end

      it "filters resolved" do
        get "/incidents", params: { status: "resolved" }

        expect(response.body).to include("/incidents/#{resolved.id}")
        expect(response.body).not_to include("/incidents/#{ongoing.id}")
      end

      it "filters by monitor and keeps the filter on the tabs" do
        other = create(:incident, check: create(:check, account: account, name: "Blog"))

        get "/incidents", params: { check_id: check.id }

        expect(response.body).to include("/incidents/#{ongoing.id}", "/incidents/#{resolved.id}")
        expect(response.body).not_to include("/incidents/#{other.id}")
        expect(response.body).to include("/incidents?check_id=#{check.id}&amp;status=ongoing")
      end

      it "shows an empty list for another account's monitor id" do
        foreign = create(:incident, check: create(:check))

        get "/incidents", params: { check_id: foreign.check_id }

        expect(response.body).to include("No incidents")
        expect(response.body).not_to include("/incidents/#{foreign.id}")
      end

      it "shows All for an unknown status" do
        get "/incidents", params: { status: "drop table" }

        expect(response.body).to include("/incidents/#{ongoing.id}", "/incidents/#{resolved.id}")
      end

      it "paginates 25 per page" do
        create_list(:incident, 26, :resolved, check: check)

        get "/incidents"
        expect(response.body.scan(%r{href="/incidents/\d+"}).size).to eq(25)

        get "/incidents", params: { page: 2 }
        expect(response.body.scan(%r{href="/incidents/\d+"}).size).to eq(3)
      end
    end

    describe "empty states" do
      { nil => "No incidents", "ongoing" => "No ongoing incidents", "resolved" => "No resolved incidents" }.each do |status, title|
        it "shows #{title}" do
          get "/incidents", params: { status: status }.compact

          expect(response.body).to include(title, "When a monitor goes down, you will see it here.")
        end
      end
    end

    describe "GET /incidents/:id" do
      it "shows an ongoing incident" do
        incident = create(:incident, check: check, cause_code: "timeout", cause_message: "<b>slow</b>",
                                     details: { resolved_ip: "93.184.215.14", final_url: "https://shop.example.com/" })
        create(:incident_event, incident: incident, data: { cause_code: "timeout" })

        get "/incidents/#{incident.id}"

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Incident on Shop", "Ongoing", "Timeout", "&lt;b&gt;slow&lt;/b&gt;", "Not yet",
                                         "93.184.215.14", "https://shop.example.com/", "Monitor went down. Cause: Timeout",
                                         "href=\"/monitors/#{check.id}\"")
        expect(response.body).not_to include("<b>slow</b>", "Resolved because", "HTTP status code")
      end

      it "shows a resolved incident with its reason" do
        incident = create(:incident, :resolved, check: check, resolution: "paused")

        get "/incidents/#{incident.id}"

        expect(response.body).to include("Resolved", "Resolved because", "Monitor was paused")
      end

      it "returns 404 for another account's incident" do
        get "/incidents/#{create(:incident).id}"

        expect(response).to have_http_status(:not_found)
      end
    end

    it "shows Incidents in the sidebar as the active item" do
      get "/incidents"

      expect(response.body).to match(%r{<a[^>]*href="/incidents"[^>]*aria-current="page"|<a[^>]*aria-current="page"[^>]*href="/incidents"})
    end
  end
end
