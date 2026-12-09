require "openssl"

# Test certificates made with OpenSSL (spec 015). Not trusted by anything.
module CertificateHelpers
  def build_certificate(common_name: "example.com", issuer_org: "Test CA", not_after: Time.utc(2027, 1, 30, 12))
    key = OpenSSL::PKey::RSA.new(2048)
    cert = OpenSSL::X509::Certificate.new
    cert.version = 2
    cert.serial = rand(1..1_000_000)
    cert.subject = OpenSSL::X509::Name.parse("/CN=#{common_name}")
    cert.issuer = OpenSSL::X509::Name.parse("/O=#{issuer_org}/CN=#{issuer_org} R1")
    cert.public_key = key.public_key
    cert.not_before = not_after - 90.days
    cert.not_after = not_after
    cert.sign(key, OpenSSL::Digest.new("SHA256"))
    cert
  end
end

RSpec.configure { |config| config.include CertificateHelpers }
