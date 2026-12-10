require "rails_helper"

RSpec.describe CustomDomainConstraint do
  def request(host, path = "/") = ActionDispatch::Request.new(Rack::MockRequest.env_for("http://#{host}#{path}"))

  it "matches verified custom domains only, never our own host" do
    create(:status_page, custom_domain: "status.acme.com").update_columns(domain_status: "verified")
    create(:status_page, custom_domain: "status.other.com")

    expect(described_class.new.matches?(request("status.acme.com"))).to be(true)
    expect(described_class.new.matches?(request("status.other.com"))).to be(false)
    expect(described_class.new.matches?(request("www.example.com"))).to be(false)
    expect(described_class.new(except_prefix: "/rails/active_storage/").matches?(request("status.acme.com", "/rails/active_storage/x"))).to be(false)
  end
end
