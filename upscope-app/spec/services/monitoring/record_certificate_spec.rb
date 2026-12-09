require "rails_helper"

RSpec.describe Monitoring::RecordCertificate do
  let(:check) { create(:check, target: "https://example.com/") }
  let(:details) { { not_after: "2027-01-30T12:00:00Z", issuer: "Let's Encrypt", subject: "example.com", host: "example.com" } }

  it "stores the certificate and the check time" do
    at = Time.utc(2026, 12, 9, 10)
    described_class.new(check, details, at).call

    expect(check.reload).to have_attributes(ssl_expires_at: Time.utc(2027, 1, 30, 12), ssl_issuer: "Let's Encrypt",
                                            ssl_subject: "example.com", ssl_checked_at: at)
  end

  it "writes only ssl_checked_at when nothing changed" do
    described_class.new(check, details, 1.hour.ago).call
    check.reload
    queries = []
    callback = ->(*, payload) { queries << payload[:sql] if payload[:sql].start_with?("UPDATE") }

    ActiveSupport::Notifications.subscribed(callback, "sql.active_record") { described_class.new(check, details.stringify_keys, Time.current).call }

    expect(queries.sole).to include("ssl_checked_at")
    expect(queries.sole).not_to include("ssl_issuer")
  end

  it "is called by ApplyResult for an outcome with a certificate" do
    outcome = Monitoring::Outcome.pass(response_time_ms: 10, status_code: 200, details: { certificate: details })

    Monitoring::ApplyResult.new(check, outcome, Time.current).call

    expect(check.reload.ssl_expires_at).to eq(Time.utc(2027, 1, 30, 12))
    expect(CheckResult.sole.details["certificate"]).to include("issuer" => "Let's Encrypt")
  end
end
