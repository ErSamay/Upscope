require "rails_helper"

RSpec.describe "Status page password", type: :request do
  let!(:page) { create(:status_page, slug: "acme", password_enabled: true, password: "correct horse") }

  it "refuses a wrong password" do
    post "/status/acme/access", params: { password: "nope" }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Wrong password.")
    expect(response.headers["Set-Cookie"].to_s).not_to include("sp_")
  end

  it "allows 10 attempts per 5 minutes per IP and page" do
    10.times { post "/status/acme/access", params: { password: "nope" } }
    expect(response).to have_http_status(:unprocessable_content)

    post "/status/acme/access", params: { password: "correct horse" }
    expect(response).to have_http_status(:too_many_requests)
    expect(response.body).to include("Too many attempts")
  end

  it "uses the password form on a custom domain too" do
    page.update!(custom_domain: "status.acme.com")
    page.update_columns(domain_status: "verified")
    host! "status.acme.com"

    post "/access", params: { password: "correct horse" }

    expect(response).to redirect_to("http://status.acme.com/")
  end

  it "returns 404 for an unknown page" do
    post "/status/nope/access", params: { password: "x" }

    expect(response).to have_http_status(:not_found)
  end
end
