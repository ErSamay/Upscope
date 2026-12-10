require "rails_helper"

RSpec.describe StatusPages::VerifyDomain do
  let(:page) { create(:status_page, custom_domain: "status.acme.com") }
  let(:now) { Time.utc(2026, 12, 9, 12) }

  before { stub_const("ENV", ENV.to_h.merge("STATUS_CNAME_TARGET" => "Domains.Upscope.example.")) }

  def verify(lookup) = described_class.new(page, lookup: lookup, now: now).call

  it "verifies a CNAME to our target" do
    expect(verify(FakeDnsLookup.new(cnames: { "status.acme.com" => "domains.upscope.example" }))).to be(true)

    expect(page.reload).to have_attributes(domain_status: "verified", domain_verified_at: now, domain_checked_at: now,
                                           domain_dns_answer: "CNAME domains.upscope.example")
  end

  it "verifies flattened records that match the target's addresses" do
    lookup = FakeDnsLookup.new(addresses: { "status.acme.com" => %w[203.0.113.9 2001:db8::9], "domains.upscope.example" => %w[2001:db8::9 203.0.113.9] })

    expect(verify(lookup)).to be(true)
    expect(page.reload.domain_dns_answer).to eq("2001:db8::9, 203.0.113.9")
  end

  it "stays pending on a wrong target, and says what DNS returned" do
    expect(verify(FakeDnsLookup.new(cnames: { "status.acme.com" => "elsewhere.example.net" }))).to be(false)

    expect(page.reload).to have_attributes(domain_status: "pending", domain_dns_answer: "CNAME elsewhere.example.net")
  end

  it "stays pending when nothing is found" do
    expect(verify(FakeDnsLookup.new)).to be(false)

    expect(page.reload.domain_dns_answer).to eq("No CNAME, A or AAAA record found")
  end

  it "moves a verified domain back to pending after 3 failed checks in a row" do
    page.update_columns(domain_status: "verified", domain_verified_at: now - 10.days)

    2.times { verify(FakeDnsLookup.new) }
    expect(page.reload).to have_attributes(domain_status: "verified", domain_failed_checks: 2)
    verify(FakeDnsLookup.new)
    expect(page.reload).to have_attributes(domain_status: "pending", domain_verified_at: nil, domain_pending_since: now, domain_failed_checks: 0)
  end

  it "does nothing without a target" do
    stub_const("ENV", ENV.to_h.except("STATUS_CNAME_TARGET"))

    expect(verify(FakeDnsLookup.new(cnames: { "status.acme.com" => "x" }))).to be(false)
    expect(page.reload.domain_checked_at).to be_nil
  end
end
