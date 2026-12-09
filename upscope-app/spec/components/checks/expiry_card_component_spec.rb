require "rails_helper"

RSpec.describe Checks::ExpiryCardComponent, type: :component do
  let(:now) { Time.utc(2026, 12, 9, 12) }

  def card(kind, **attrs)
    check = build(:check, target: "https://shop.example.com/", **attrs)
    render_inline(described_class.new(check: check, kind: kind, now: now))
    page.find("p[data-tone]")
  end

  it "says not checked yet" do
    expect(card(:ssl)).to have_text("Not checked yet")
    expect(page.find("p[data-tone]")["data-tone"]).to eq("muted")
    expect(card(:domain)).to have_text("Not checked yet")
  end

  {
    54.days => [ "Expires in 54 days (Feb 1, 2027)", "up" ],
    30.days => [ "Expires in 30 days (Jan 8, 2027)", "warn" ],
    7.days => [ "Expires in 7 days (Dec 16, 2026)", "warn" ],
    6.days => [ "Expires in 6 days (Dec 15, 2026)", "down" ],
    -3.days => [ "Expired 3 days ago (Dec 6, 2026)", "down" ]
  }.each do |offset, (text, tone)|
    it "shows #{text} as #{tone}" do
      node = card(:ssl, ssl_expires_at: now + offset + 1.hour)

      expect(node).to have_text(text)
      expect(node["data-tone"]).to eq(tone)
    end
  end

  it "shows the SSL issuer, subject and check time" do
    card(:ssl, ssl_expires_at: now + 54.days, ssl_issuer: "Let's Encrypt", ssl_subject: "shop.example.com", ssl_checked_at: now - 2.hours)

    expect(page).to have_text("Issuer: Let's Encrypt")
    expect(page).to have_text("Certificate for: shop.example.com")
    expect(page).to have_text("Checked 2h ago")
  end

  it "shows the domain states" do
    expect(card(:domain, domain_lookup_status: "unsupported_tld")).to have_text("Unknown: this domain's registry does not offer RDAP lookups")
    expect(card(:domain, domain_lookup_status: "not_found")).to have_text("Unknown: the registry has no record of this domain")
    expect(card(:domain, domain_lookup_status: "ok", domain_name: "example.com", domain_expires_at: now + 250.days))
      .to have_text("Expires in 250 days")
  end

  it "shows a lookup error with the last known date" do
    error = card(:domain, domain_lookup_status: "error", domain_lookup_error: "timeout", domain_expires_at: now + 100.days)

    expect(error).to have_text("Could not check: timeout")
    expect(error["data-tone"]).to eq("warn")
    expect(page).to have_text("Last known expiry: Mar 19, 2027")
  end
end
