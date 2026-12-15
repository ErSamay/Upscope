require "rails_helper"

RSpec.describe Plans::ApplyPlanChange do
  let(:account) { create(:account, :business) }

  def downgrade(to)
    account.update!(plan_key: to)
    described_class.new(account, from: "business", to: to).call
  end

  it "pauses the newest monitors over the limit with reason plan_limit, and deletes nothing" do
    Check.insert_all(Array.new(50) { |n| { account_id: account.id, name: "old#{n}", kind: "http", target: "https://o#{n}.example.com",
                                           interval_seconds: 300, timeout_seconds: 30, created_at: 3.days.ago, updated_at: 3.days.ago } })
    middle = create(:check, account: account, created_at: 2.days.ago)
    newest = create(:check, account: account, created_at: 1.day.ago)

    paused = downgrade("free")

    expect(paused).to contain_exactly(middle, newest)
    expect(newest.reload).to be_paused
    expect(newest.pauses.sole.reason).to eq("plan_limit")
    expect(account.checks.where(status: "paused").count).to eq(2)
    expect(account.checks.count).to eq(52)
  end

  it "raises intervals below the new minimum and reschedules" do
    check = create(:check, account: account, interval_seconds: 30, timeout_seconds: 10, next_check_at: 1.hour.from_now)

    downgrade("free")

    expect(check.reload.interval_seconds).to eq(300)
    expect(check.next_check_at).to be <= 301.seconds.from_now
  end

  it "disables webhook channels with reason plan and re-enables them on upgrade, leaving other disabled ones" do
    hook = create(:alert_channel, :chat, account: account, kind: "webhook", name: "Hook", secret: { webhook_url: "https://hooks.example.com/x" })
    gone = create(:alert_channel, :chat, account: account, kind: "webhook", name: "Gone", secret: { webhook_url: "https://hooks.example.com/y" })
    gone.disable!("Endpoint gone")
    slack = create(:alert_channel, :slack, account: account)

    downgrade("free")
    expect(hook.reload.disabled_reason).to eq("plan")
    expect(slack.reload.disabled_at).to be_nil

    account.update!(plan_key: "starter")
    described_class.new(account, from: "free", to: "starter").call
    expect(hook.reload.disabled_at).to be_nil
    expect(gone.reload.disabled_reason).to eq("Endpoint gone")
  end

  it "on upgrade resumes only plan_limit pauses, oldest first, within the new limit" do
    account.update!(plan_key: "free")
    by_plan = create(:check, account: account, created_at: 2.days.ago)
    Monitoring::PauseCheck.new(by_plan, reason: "plan_limit").call
    by_user = create(:check, account: account, created_at: 1.day.ago)
    Monitoring::PauseCheck.new(by_user).call

    account.update!(plan_key: "team")
    described_class.new(account, from: "free", to: "team").call

    expect(by_plan.reload).to be_pending
    expect(by_user.reload).to be_paused
  end
end
