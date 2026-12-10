require "rails_helper"

RSpec.describe Maintenance::ApplyWindowsJob do
  let(:account) { create(:account) }
  let(:now) { Time.utc(2026, 12, 13, 3) }
  let!(:api) { create(:check, account: account, status: "up") }
  let!(:web) { create(:check, account: account, status: "up") }

  def window(**attrs)
    create(:maintenance_window, account: account, applies_to_all: false,
                                maintenance_window_checks_attributes: [ { check_id: api.id } ], **attrs)
  end

  it "starts maintenance for covered checks and ends it when no window covers them" do
    window

    described_class.perform_now(now: now)
    expect(api.reload.status).to eq("maintenance")
    expect(web.reload.status).to eq("up")

    described_class.perform_now(now: now + 2.hours)
    expect(api.reload.status).to eq("pending")
  end

  it "keeps a check in while any of two overlapping windows covers it" do
    window
    window(duration_minutes: 240)

    described_class.perform_now(now: now)
    described_class.perform_now(now: now + 2.hours)
    expect(api.reload.status).to eq("maintenance")
    described_class.perform_now(now: now + 4.hours)
    expect(api.reload.status).to eq("pending")
  end

  it "lets pause win" do
    api.update!(status: "paused")
    window

    described_class.perform_now(now: now)
    expect(api.reload.status).to eq("paused")
  end

  it "ends maintenance when the window is deleted or disabled" do
    first = window
    described_class.perform_now(now: now)
    first.destroy!
    described_class.perform_now(now: now + 1.minute)
    expect(api.reload.status).to eq("pending")

    second = window
    described_class.perform_now(now: now + 2.minutes)
    second.update!(enabled: false)
    described_class.perform_now(now: now + 3.minutes)
    expect(api.reload.status).to eq("pending")
  end

  it "puts monitors created during an all-monitors window in at the next run" do
    create(:maintenance_window, account: account, applies_to_all: true)
    described_class.perform_now(now: now)
    late = create(:check, account: account, status: "pending")

    described_class.perform_now(now: now + 1.minute)
    expect([ api, web, late ].map { it.reload.status }).to all(eq("maintenance"))
  end
end
