require "rails_helper"

# == Schema Information
#
# Table name: status_pages
# Database name: primary
#
#  id                       :bigint           not null, primary key
#  accent_color             :string(7)        default("#5b5bf0"), not null
#  alignment                :string           default("left"), not null
#  custom_domain            :string(253)
#  density                  :string           default("wide"), not null
#  domain_checked_at        :datetime
#  domain_dns_answer        :string(255)
#  domain_failed_checks     :integer          default(0), not null
#  domain_pending_since     :datetime
#  domain_status            :string           default("none"), not null
#  domain_verified_at       :datetime
#  footer_text              :string(200)
#  homepage_url             :string(2048)
#  name                     :string(100)      not null
#  password_digest          :string
#  password_enabled         :boolean          default(FALSE), not null
#  search_indexing          :boolean          default(TRUE), not null
#  show_branding            :boolean          default(TRUE), not null
#  show_groups              :boolean          default(FALSE), not null
#  show_incidents           :boolean          default(TRUE), not null
#  show_uptime              :boolean          default(TRUE), not null
#  slug                     :string(50)       not null
#  subscriber_delay_minutes :integer          default(5), not null
#  subscriptions_enabled    :boolean          default(TRUE), not null
#  theme                    :string           default("system"), not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :bigint           not null
#
# Indexes
#
#  index_status_pages_on_account_id           (account_id)
#  index_status_pages_on_lower_custom_domain  (lower((custom_domain)::text)) UNIQUE WHERE (custom_domain IS NOT NULL)
#  index_status_pages_on_lower_slug           (lower((slug)::text)) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#
RSpec.describe StatusPage do
  let(:account) { create(:account) }

  def page(**attrs) = build(:status_page, account: account, **attrs)

  describe "slug" do
    it "is normalized, and allows letters, digits and inner dashes from 3 to 50 characters" do
      expect(page(slug: "  Acme-Status ").tap(&:valid?).slug).to eq("acme-status")
      %w[abc a1b acme-status-2].each { expect(page(slug: it)).to be_valid }
      ([ "ab", "-abc", "abc-", "acme status", "acme_status", "a" * 51 ]).each do |slug|
        expect(page(slug: slug)).not_to be_valid, slug
      end
    end

    it "explains the format and rejects reserved words" do
      expect(page(slug: "acme status").tap(&:valid?).errors[:slug]).to include(a_string_starting_with("can use only lowercase"))
      expect(page(slug: "admin").tap(&:valid?).errors[:slug]).to eq([ "is reserved" ])
    end

    it "is unique across accounts, case insensitive" do
      create(:status_page, slug: "acme")

      expect(page(slug: "ACME").tap(&:valid?).errors[:slug]).to eq([ "has already been taken" ])
    end
  end

  describe "monitors" do
    it "saves nested rows, and removes rows marked for destruction" do
      checks = create_list(:check, 2, account: account)
      status_page = page
      status_page.status_page_checks_attributes = checks.each_with_index.map { |check, i| { check_id: check.id, position: i } }
      status_page.save!

      row = status_page.status_page_checks.first
      status_page.update!(status_page_checks_attributes: [ { id: row.id, _destroy: "1" } ])
      expect(status_page.reload.checks).to eq([ checks.last ])
    end

    it "orders rows by position" do
      status_page = create(:status_page, account: account)
      second = create(:status_page_check, status_page: status_page, position: 2)
      first = create(:status_page_check, status_page: status_page, position: 1)

      expect(status_page.reload.status_page_checks).to eq([ first, second ])
    end

    it "allows at most 100 monitors" do
      status_page = page
      101.times { |i| status_page.status_page_checks.build(check: build_stubbed(:check, account: account), position: i) }
      allow(Check).to receive(:where).and_return(instance_double(ActiveRecord::Relation, count: 101))

      expect(status_page.tap(&:valid?).errors[:status_page_checks]).to include("can have at most 100 monitors")
    end

    it "rejects monitors of another account" do
      status_page = page(status_page_checks_attributes: [ { check_id: create(:check).id } ])

      expect(status_page.tap(&:valid?).errors.full_messages).to include("Monitors must belong to your account")
    end
  end

  it "changes the public cache version when a monitor's status changes" do
    status_page = create(:status_page, account: account)
    row = create(:status_page_check, status_page: status_page)
    before = status_page.cache_version_for_public

    row.check.update!(status: "down", status_changed_at: 1.minute.from_now)

    expect(status_page.cache_version_for_public).not_to eq(before)
  end
  describe "branding and access (spec 022)" do
    it "accepts only hex accent colors and http homepage links" do
      expect(page(accent_color: "#AABBCC").tap(&:valid?).accent_color).to eq("#aabbcc")
      expect(page(accent_color: "red").tap(&:valid?).errors[:accent_color]).to eq([ "must be a hex color like #5b5bf0" ])
      expect(page(homepage_url: "javascript:alert(1)").tap(&:valid?).errors[:homepage_url]).to eq([ "must start with http:// or https://" ])
      expect(page(homepage_url: "https://acme.com")).to be_valid
      expect(page(footer_text: "a" * 201)).not_to be_valid
      expect(page(theme: "neon")).not_to be_valid
    end

    it "takes PNG logos up to 300 KB, and sniffs the real type" do
      ok = page.tap { it.logo.attach(io: file_fixture("logo.png").open, filename: "logo.png") }
      expect(ok).to be_valid

      svg = page.tap { it.logo.attach(io: file_fixture("svg_named.png").open, filename: "logo.png", content_type: "image/png") }
      expect(svg.tap(&:valid?).errors[:logo]).to eq([ "must be a PNG, JPEG or WebP image" ])

      big = page.tap { it.logo.attach(io: StringIO.new(file_fixture("logo.png").binread + ("0" * 301.kilobytes)), filename: "big.png") }
      expect(big.tap(&:valid?).errors[:logo]).to eq([ "must be 300 KB or smaller" ])
    end

    it "needs a password of 8 or more when protected, and keeps it when a blank one is given" do
      expect(page(password_enabled: true).tap(&:valid?).errors[:password]).to eq([ "can't be blank" ])
      expect(page(password_enabled: true, password: "short").tap(&:valid?).errors[:password]).to include(a_string_matching(/too short/))

      protected_page = create(:status_page, account: account, password_enabled: true, password: "correct horse")
      token = protected_page.access_token
      protected_page.update!(password: "")
      expect(protected_page.reload.authenticate_password("correct horse")).to be_truthy
      expect(protected_page.access_token).to eq(token)
      protected_page.update!(password: "battery staple")
      expect(protected_page.access_token).not_to eq(token)
      expect(protected_page).to be_protected
      expect(protected_page.tap { it.search_indexing = true }).not_to be_indexable
    end
  end

  describe "custom domain (spec 022)" do
    it "allows subdomains only, unique, never ours" do
      expect(page(custom_domain: " Status.Acme.com. ").tap(&:valid?).custom_domain).to eq("status.acme.com")
      expect(page(custom_domain: "acme.com").tap(&:valid?).errors[:custom_domain]).to eq([ "Use a subdomain like status.acme.com" ])
      expect(page(custom_domain: "not a host").tap(&:valid?).errors[:custom_domain]).to eq([ "is not a valid domain name" ])
      create(:status_page, custom_domain: "status.acme.com")
      expect(page(custom_domain: "STATUS.acme.com").tap(&:valid?).errors[:custom_domain]).to eq([ "has already been taken" ])

      stub_const("ENV", ENV.to_h.merge("APP_HOST" => "app.upscope.example"))
      expect(page(custom_domain: "status.upscope.example").tap(&:valid?).errors[:custom_domain]).to eq([ "cannot be an Upscope domain" ])
    end

    it "moves to pending when set or changed, and to none when cleared" do
      status_page = create(:status_page, account: account)
      status_page.update!(custom_domain: "status.acme.com")
      expect(status_page).to have_attributes(domain_status: "pending", domain_verified_at: nil)
      expect(status_page.domain_pending_since).to be_within(1.second).of(Time.current)

      status_page.update_columns(domain_status: "verified", domain_verified_at: Time.current)
      status_page.update!(custom_domain: "www.acme.com")
      expect(status_page).to have_attributes(domain_status: "pending", domain_verified_at: nil)

      status_page.update!(custom_domain: "")
      expect(status_page).to have_attributes(custom_domain: nil, domain_status: "none", domain_pending_since: nil)
    end

    it "finds verified pages by host, caches the answer for 60 seconds, and never looks up our own hosts" do
      status_page = create(:status_page, custom_domain: "status.acme.com")
      status_page.update_columns(domain_status: "verified")
      allow(Rails).to receive(:cache).and_return(ActiveSupport::Cache::MemoryStore.new)

      expect(StatusPage.for_host("STATUS.acme.com")).to eq(status_page)
      expect(count_queries { StatusPage.for_host("status.acme.com") }).to eq(1) # the page itself, not the host lookup
      expect(count_queries { 2.times { StatusPage.for_host("nobody.example.org") } }).to eq(1)
      expect(count_queries { StatusPage.for_host("www.example.com") }).to eq(0)
      expect(count_queries { StatusPage.for_host("10.0.0.1") }).to eq(0)

      status_page.update_columns(domain_status: "pending")
      StatusPage.forget_host("status.acme.com")
      expect(StatusPage.for_host("status.acme.com")).to be_nil
    end
  end
end
