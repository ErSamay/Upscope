require "rails_helper"

RSpec.describe "TLS permission for custom domains", type: :request do
  before do
    stub_const("ENV", ENV.to_h.merge("TLS_ASK_TOKEN" => "ask-token"))
    create(:status_page, custom_domain: "status.acme.com").update_columns(domain_status: "verified")
    create(:status_page, custom_domain: "status.pending.com")
  end

  it "says yes only for verified domains with the token" do
    get "/internal/tls/allowed", params: { domain: "STATUS.acme.com", token: "ask-token" }
    expect(response).to have_http_status(:ok)

    get "/internal/tls/allowed", params: { domain: "status.pending.com", token: "ask-token" }
    expect(response).to have_http_status(:not_found)

    get "/internal/tls/allowed", params: { domain: "random.example.org", token: "ask-token" }
    expect(response).to have_http_status(:not_found)

    get "/internal/tls/allowed", params: { domain: "status.acme.com" }
    expect(response).to have_http_status(:not_found)

    get "/internal/tls/allowed", params: { domain: "status.acme.com", token: "wrong" }
    expect(response).to have_http_status(:not_found)
  end
end
