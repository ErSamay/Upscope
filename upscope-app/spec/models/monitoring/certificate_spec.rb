require "rails_helper"

RSpec.describe Monitoring::Certificate do
  it "is built from an X509 certificate" do
    cert = build_certificate(common_name: "shop.example.com", issuer_org: "Let's Encrypt", not_after: Time.utc(2027, 1, 30, 12))

    certificate = described_class.from_x509(cert, host: "shop.example.com")

    expect(certificate).to have_attributes(not_after: Time.utc(2027, 1, 30, 12), issuer: "Let's Encrypt",
                                           subject: "shop.example.com", host: "shop.example.com")
    expect(certificate.to_details).to eq(not_after: "2027-01-30T12:00:00Z", issuer: "Let's Encrypt",
                                         subject: "shop.example.com", host: "shop.example.com")
  end
end
