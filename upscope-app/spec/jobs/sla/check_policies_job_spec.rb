require "rails_helper"

RSpec.describe Sla::CheckPoliciesJob do
  let(:owner) { create(:user, :with_account) }
  let(:account) { owner.accounts.sole }
  let!(:policy) { create(:sla_policy, account: account, target_percent: 99, warning_percent: 99.5) }
  let(:check) { create(:check, account: account, created_at: Time.zone.parse("2026-10-01")) }

  def down(from, minutes)
    create(:incident, :resolved, check: check, started_at: from, resolved_at: from + minutes.minutes)
  end

  it "emails owners and admins once when the verdict gets worse, and not for improvements" do
    create(:membership, account: account, role: "admin")
    create(:membership, account: account, role: "member")
    # 100 minutes in the first 10 days is 99.31%: at risk. By Nov 30 it is 99.76%: met.
    down(Time.zone.parse("2026-11-02"), 100)

    expect { described_class.perform_now(now: Time.zone.parse("2026-11-11")) }.to have_enqueued_mail(SlaMailer, :at_risk).twice
    expect(policy.reload).to have_attributes(last_verdict: "at_risk", last_verdict_period_start: Date.new(2026, 11, 1))

    expect { described_class.perform_now(now: Time.zone.parse("2026-11-11 00:15")) }.not_to have_enqueued_mail(SlaMailer)

    # Recovers to met: stored, no email.
    expect { described_class.perform_now(now: Time.zone.parse("2026-11-30")) }.not_to have_enqueued_mail(SlaMailer)
    expect(policy.reload.last_verdict).to eq("met")
  end

  it "emails again when it gets worse after improving, and starts over in a new period" do
    down(Time.zone.parse("2026-11-02"), 600)
    expect { described_class.perform_now(now: Time.zone.parse("2026-11-03")) }.to have_enqueued_mail(SlaMailer, :breached)

    down(Time.zone.parse("2026-12-01 01:00"), 60)
    expect { described_class.perform_now(now: Time.zone.parse("2026-12-01 04:00")) }.to have_enqueued_mail(SlaMailer, :breached)
    expect(policy.reload.last_verdict_period_start).to eq(Date.new(2026, 12, 1))
  end
end
