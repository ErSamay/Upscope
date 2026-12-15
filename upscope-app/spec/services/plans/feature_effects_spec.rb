require "rails_helper"

# What a missing plan feature changes outside the forms (spec 031).
RSpec.describe "Plan feature effects" do
  let(:account) { create(:account, :free) }

  it "refuses to resume a monitor while the workspace is over its monitor limit" do
    Check.insert_all(Array.new(50) { |n| { account_id: account.id, name: "m#{n}", kind: "http", target: "https://m#{n}.example.com",
                                           interval_seconds: 300, timeout_seconds: 30 } })
    check = create(:check, account: create(:account), interval_seconds: 300).tap { it.update_column(:account_id, account.id) }.reload
    Monitoring::PauseCheck.new(check, reason: "plan_limit").call

    expect { Monitoring::ResumeCheck.new(check).call }.to raise_error(Plans::LimitReached, "Your plan allows 50 monitors. Delete some or upgrade.")
    expect(check.reload).to be_paused
  end

  it "turns status page settings on only with the feature, and keeps an existing password working" do
    page = create(:status_page, account: account)

    page.assign_attributes(show_branding: false, password_enabled: true, password: "secret-pass-123", custom_domain: "status.acme.com")
    expect(page).not_to be_valid
    expect(page.errors.attribute_names).to include(:show_branding, :password_enabled, :custom_domain)

    page.reload.update!(subscriptions_enabled: false)
    expect(page.update(subscriptions_enabled: true)).to be(false)

    protected_page = create(:status_page, account: create(:account, :starter), password_enabled: true, password: "secret-pass-123")
    protected_page.account.update!(plan_key: "free")
    expect(protected_page.reload).to be_protected
    expect(protected_page.update(name: "Renamed")).to be(true)
  end

  it "shows branding, stops sign-ups and the custom domain after a downgrade" do
    page = create(:status_page, account: create(:account, :starter), show_branding: false, custom_domain: "status.acme.com")
    page.update_columns(domain_status: "verified", domain_verified_at: Time.current)
    expect(page).to have_attributes(branding_shown?: false, subscriptions_open?: true, custom_domain_live?: true)

    page.account.update!(plan_key: "free")
    page.reload
    Rails.cache.clear

    expect(page).to have_attributes(branding_shown?: true, subscriptions_open?: false, custom_domain_live?: false)
    expect(StatusPage.for_host("status.acme.com")).to be_nil
    expect(StatusPages::Urls.page(page)).to include("/status/#{page.slug}")
  end

  it "skips maintenance windows and SLA emails while the plan lacks them" do
    check = create(:check, account: account, created_at: 30.days.ago)
    create(:maintenance_window, account: account, starts_on: Date.new(2026, 12, 10), start_time: "09:00", duration_minutes: 120)
    create(:sla_policy, account: account, target_percent: 99, warning_percent: 99.5)
    create(:incident, :resolved, check: check, started_at: Time.zone.parse("2026-12-02"), resolved_at: Time.zone.parse("2026-12-03"))
    create(:membership, account: account, role: "owner")

    Maintenance::ApplyWindowsJob.perform_now(now: Time.zone.parse("2026-12-10 10:00"))
    expect(check.reload).not_to be_maintenance
    expect { Sla::CheckPoliciesJob.perform_now(now: Time.zone.parse("2026-12-10 10:00")) }.not_to have_enqueued_mail(SlaMailer)

    account.update!(plan_key: "team")
    Maintenance::ApplyWindowsJob.perform_now(now: Time.zone.parse("2026-12-10 10:00"))
    expect(check.reload).to be_maintenance
    expect { Sla::CheckPoliciesJob.perform_now(now: Time.zone.parse("2026-12-10 10:00")) }.to have_enqueued_mail(SlaMailer, :breached)
  end
end
