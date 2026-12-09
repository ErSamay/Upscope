require "rails_helper"

RSpec.describe Monitoring::RefreshDomainExpiryJob do
  let(:client) { instance_double(Monitoring::Rdap::Client) }

  before do
    stub_const("#{described_class}::THROTTLE_SECONDS", 0)
    allow(Monitoring::Rdap::Client).to receive(:new).and_return(client)
  end

  it "looks up each domain once and writes every check of it" do
    a = create(:check, target: "https://www.example.com/")
    b = create(:check, kind: "ping", target: "api.example.com")
    other = create(:check, target: "https://shop.example.org/")
    ip = create(:check, kind: "ping", target: "93.184.215.14")
    off = create(:check, target: "https://off.example.net/", domain_expiry_reminders: false)
    allow(client).to receive(:expiration_for).with("example.com").and_return(Time.utc(2027, 8, 13, 4))
    allow(client).to receive(:expiration_for).with("example.org").and_raise(Monitoring::Rdap::NotFound)

    described_class.perform_now

    expect(client).to have_received(:expiration_for).twice
    [ a, b ].each do |check|
      expect(check.reload).to have_attributes(domain_name: "example.com", domain_expires_at: Time.utc(2027, 8, 13, 4),
                                              domain_lookup_status: "ok")
    end
    expect(other.reload).to have_attributes(domain_name: "example.org", domain_lookup_status: "not_found")
    expect([ ip.reload.domain_lookup_status, off.reload.domain_lookup_status ]).to eq([ nil, nil ])
  end

  it "records unsupported TLDs and keeps the last date on errors" do
    io = create(:check, target: "https://app.example.io/")
    com = create(:check, target: "https://example.com/", domain_name: "example.com", domain_expires_at: Time.utc(2027, 1, 1),
                         domain_lookup_status: "ok", domain_checked_at: 2.days.ago)
    allow(client).to receive(:expiration_for).with("example.io").and_raise(Monitoring::Rdap::Unsupported, "no server")
    allow(client).to receive(:expiration_for).with("example.com").and_raise(Monitoring::Rdap::LookupError, "timeout")

    described_class.perform_now

    expect(io.reload).to have_attributes(domain_lookup_status: "unsupported_tld", domain_expires_at: nil)
    expect(com.reload).to have_attributes(domain_lookup_status: "error", domain_lookup_error: "timeout",
                                          domain_expires_at: Time.utc(2027, 1, 1))
  end

  it "skips a domain looked up in the last 20 hours and copies it to new checks" do
    create(:check, target: "https://example.com/", domain_name: "example.com", domain_expires_at: Time.utc(2027, 8, 13),
                   domain_lookup_status: "ok", domain_checked_at: 19.hours.ago)
    fresh = create(:check, target: "https://www.example.com/")
    allow(client).to receive(:expiration_for)

    described_class.perform_now

    expect(client).not_to have_received(:expiration_for)
    expect(fresh.reload).to have_attributes(domain_name: "example.com", domain_expires_at: Time.utc(2027, 8, 13), domain_lookup_status: "ok")
  end

  it "looks up again after 20 hours" do
    create(:check, target: "https://example.com/", domain_name: "example.com", domain_lookup_status: "ok", domain_checked_at: 21.hours.ago)
    allow(client).to receive(:expiration_for).and_return(Time.utc(2027, 8, 13))

    described_class.perform_now

    expect(client).to have_received(:expiration_for).once
  end
end
