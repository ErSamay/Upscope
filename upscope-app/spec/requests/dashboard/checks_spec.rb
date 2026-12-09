require "rails_helper"

RSpec.describe "Monitors", type: :request do
  let(:user) { create(:user, :with_account) }
  let(:account) { user.accounts.sole }
  let(:other_check) { create(:check) }
  let(:valid_params) { { check: { target: "https://example.com", name: "", interval_seconds: 60, timeout_seconds: 10 } } }

  context "when logged out" do
    it "redirects every action to /login" do
      check = create(:check)
      requests = [
        -> { get "/monitors" }, -> { get "/monitors/new" }, -> { post "/monitors", params: valid_params },
        -> { get "/monitors/#{check.id}/edit" }, -> { patch "/monitors/#{check.id}", params: valid_params },
        -> { delete "/monitors/#{check.id}" }
      ]

      requests.each do |request|
        request.call
        expect(response).to redirect_to("/login")
      end
      expect(Check.count).to eq(1)
    end
  end

  context "when logged in" do
    before { sign_in user }

    describe "GET /monitors" do
      it "shows the empty state" do
        get "/monitors"

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("No monitors yet", "Add a URL and Upscope will check it for you.")
      end

      it "lists only this account's monitors, ordered by name" do
        create(:check, account: account, name: "beta")
        create(:check, account: account, name: "Alpha", interval_seconds: 600)
        create(:check, name: "Other account")

        get "/monitors"

        expect(response.body).to include("Alpha", "beta", "Every 10 min", "Not checked yet", "HTTP")
        expect(response.body.index("Alpha")).to be < response.body.index("beta")
        expect(response.body).not_to include("Other account")
        expect(response.body).to include('aria-current="page"')
      end

      it "paginates 25 per page" do
        create_list(:check, 26, account: account)

        get "/monitors"
        expect(response.body.scan('<tr id="check_').size).to eq(25)
        expect(response.body).to include("ui-pagination")

        get "/monitors", params: { page: 2 }
        expect(response.body.scan('<tr id="check_').size).to eq(1)
      end
    end

    describe "GET /monitors/new" do
      it "shows the form" do
        get "/monitors/new"

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("New monitor", "HTTP(S)", "Create monitor", "5 minutes")
        expect(response.body).not_to include("Danger zone")
      end
    end

    describe "POST /monitors" do
      it "creates a pending monitor named after the host" do
        expect { post "/monitors", params: valid_params }.to change(account.checks, :count).by(1)

        check = account.checks.last
        expect(check).to have_attributes(name: "example.com", status: "pending", interval_seconds: 60, timeout_seconds: 10)
        expect(check.next_check_at).to be <= 60.seconds.from_now
        expect(response).to redirect_to("/monitors")
        expect(response).to have_http_status(:see_other)
        expect(flash[:notice]).to eq("Monitor created.")
      end

      it "returns 422 with field errors for invalid input" do
        post "/monitors", params: { check: { target: "example.com", interval_seconds: 30, timeout_seconds: 60 } }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("must start with http:// or https://", "must be shorter than the check interval")
        expect(Check.count).to eq(0)
      end

      it "ignores kind, status and scheduling params" do
        post "/monitors", params: { check: valid_params[:check].merge(kind: "ping", status: "up", next_check_at: 1.year.from_now) }

        check = account.checks.last
        expect([ check.kind, check.status ]).to eq(%w[http pending])
        expect(check.next_check_at).to be < 1.day.from_now
      end
    end

    describe "GET /monitors/:id/edit" do
      it "shows the form with the danger zone" do
        check = create(:check, account: account, name: "Shop")

        get "/monitors/#{check.id}/edit"

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Save changes", "Danger zone", "delete-check-modal", "Delete Shop? Its history will be removed.")
      end

      it "returns 404 for another account's monitor" do
        get "/monitors/#{other_check.id}/edit"

        expect(response).to have_http_status(:not_found)
      end
    end

    describe "PATCH /monitors/:id" do
      let(:check) { create(:check, account: account, name: "Shop", interval_seconds: 3600, next_check_at: 50.minutes.from_now) }

      it "updates and reschedules for a shorter interval" do
        freeze_time do
          patch "/monitors/#{check.id}", params: { check: { name: "Store", interval_seconds: 60, timeout_seconds: 10 } }

          expect(check.reload).to have_attributes(name: "Store", interval_seconds: 60)
          expect(check.next_check_at).to eq(1.minute.from_now)
          expect(response).to redirect_to("/monitors")
          expect(flash[:notice]).to eq("Monitor updated.")
        end
      end

      it "does not reschedule when the interval is unchanged" do
        original = check.next_check_at

        patch "/monitors/#{check.id}", params: { check: { name: "Store" } }

        expect(check.reload.next_check_at).to be_within(1.second).of(original)
      end

      it "returns 422 for invalid input" do
        patch "/monitors/#{check.id}", params: { check: { target: "http://localhost" } }

        expect(response).to have_http_status(:unprocessable_content)
        expect(check.reload.target).not_to eq("http://localhost")
      end

      it "returns 404 for another account's monitor" do
        patch "/monitors/#{other_check.id}", params: { check: { name: "Hacked" } }

        expect(response).to have_http_status(:not_found)
        expect(other_check.reload.name).not_to eq("Hacked")
      end
    end

    describe "DELETE /monitors/:id" do
      it "deletes the monitor" do
        check = create(:check, account: account)

        expect { delete "/monitors/#{check.id}" }.to change(Check, :count).by(-1)
        expect(response).to redirect_to("/monitors")
        expect(flash[:notice]).to eq("Monitor deleted.")
      end

      it "returns 404 for another account's monitor" do
        other_check

        expect { delete "/monitors/#{other_check.id}" }.not_to change(Check, :count)
        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
