require "rails_helper"

RSpec.describe StatusPages::VerifyPendingDomainsJob do
  let(:now) { Time.utc(2026, 12, 9, 12) }

  def page(status, **attrs)
    create(:status_page, custom_domain: "s#{SecureRandom.hex(3)}.acme.com").tap { it.update_columns(domain_status: status, **attrs) }
  end

  it "verifies pending domains, fails them after 72 hours, and re-checks verified ones daily" do
    fresh = page("pending", domain_pending_since: now - 1.hour)
    old = page("pending", domain_pending_since: now - 73.hours)
    stale = page("verified", domain_checked_at: now - 25.hours)
    recent = page("verified", domain_checked_at: now - 1.hour)
    checked = []
    allow(StatusPages::VerifyDomain).to receive(:new) { |page, **| checked << page.id; instance_double(StatusPages::VerifyDomain, call: true) }

    described_class.perform_now(now: now)

    expect(checked).to contain_exactly(fresh.id, stale.id)
    expect(old.reload.domain_status).to eq("failed")
    expect(recent.reload.domain_status).to eq("verified")
  end
end
